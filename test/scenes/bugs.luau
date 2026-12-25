-- Scenes for the bugs of the reports that can be played without a look at the screen.
local Combat, Items, Moves = require "@combat", require "@items", require "@moves"
local Panels, Places = require "@panels", require "@places"
local Spells, Units = require "@spells", require "@units"
local more, skyfall, types = require "more", require "skyfall", require "types"
local witch = require "witch"
local at, me, foe = Places.at, Player(0), Player(1)

local function close(a: number, b: number): boolean return math.abs(a - b) < 0.6 end

-- What a file of scenes defines is not in the open map, as with a spell that a save brings.
local novas: {number} = {}
local nova = Spells.spell {
  id = "A200", name = "Nova", target = "none", ranks = 3, mana = { 30, 40, 50 }, cooldown = 9,
  cast = function(c) table.insert(novas, c.rank) end,
}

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
      local has = ask(me, function() return `{BlzFrameGetAlpha(f)} {BlzFrameGetEnable(f)}` end)
      check("not see-through, and not grey", has == "255 true", has)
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

scene("bug 10: a skill that a hero learns while a script lends it stays", function()
  local hero, aura = Units.spawn("Hpal", me, at(0, 0)), FourCC("AHad")
  local function level(): number return GetUnitAbilityLevel(hero, aura) end
  SetHeroLevel(hero, 3, false) -- which a second rank needs
  local points = GetHeroSkillPoints(hero)
  local lent = run("aura", function()
    Spells.teach(hero, "AHad")
    wait(math.huge)
  end)
  check("the script lends him the first rank", level() == 1, level())
  SelectHeroSkill(hero, aura) -- as when the player clicks on it
  check("he learns it, for a point", GetHeroSkillPoints(hero) == points - 1)
  stop(lent)
  check("what he learned is his", level() == 1, level())
  check("and the point is spent on it", GetHeroSkillPoints(hero) == points - 1)
end)

scene("bug 11: a spell that a script teaches and an item lends", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  local function has(): number return GetUnitAbilityLevel(hero, skyfall.code) end
  local taught = run("a while", function()
    Spells.teach(hero, skyfall, 3)
    wait(math.huge)
  end)
  local scroll = UnitAddItemById(hero, FourCC(types.scroll.id))
  wait(0.2)
  check("the rank that the script gives counts", has() == 3, has())
  stop(taught)
  wait(0.2)
  check("then the item lends its first", has() == 1, has())
  UnitRemoveItem(hero, scroll)
  wait(0.2)
  check("and without it he has none", has() == 0, has())
end)

scene("bug 11: a skill that he learns, an item lends and a script teaches", function()
  for _, item in { types.lamp, types.gloves } do -- one that he carries, and one that he wears
    local hero, light = Units.spawn("Hpal", me, at(0, 0)), FourCC("AHhb")
    local function has(): number return GetUnitAbilityLevel(hero, light) end
    for _, bag in { "AEqu", "AIni" } do UnitAddAbility(hero, FourCC(bag)) end
    SetHeroLevel(hero, 5, false)
    SelectHeroSkill(hero, light)
    local i = UnitAddItemById(hero, FourCC(item.id))
    UnitEquipItem(hero, i)
    local s = run("a while", function()
      Spells.teach(hero, "AHhb", 2)
      wait(math.huge)
    end)
    check(`{item.name}: the second of the script counts`, has() == 2, has())
    SelectHeroSkill(hero, light)
    wait(0.2)
    stop(s)
    check(`{item.name}: then the first of the item`, has() == 1, has())
    UnitRemoveItem(hero, i)
    check(`{item.name}: and without it the two that he learned`, has() == 2, has())
  end
end)

scene("bug 11: an item whose spell a script teaches is ready no sooner, and works", function()
  local hero, casts = Units.spawn("Hpal", me, at(0, 0), 0), 0
  local wand = UnitAddItemById(hero, FourCC(types.wand.id))
  local function left(): number return BlzGetUnitAbilityCooldownRemaining(hero, skyfall.code) end
  event("effect", EVENT_PLAYER_UNIT_SPELL_EFFECT, GetSpellAbilityId)():on(function(code)
    if code == skyfall.code then casts += 1 end
  end)
  wait(0.1)
  UnitUseItemPoint(hero, wand, 400, 0)
  wait(1)
  local before = left()
  run("a moment", function()
    Spells.teach(hero, skyfall, 3)
    check("not while it is taught", close(left(), before), `{before}, then {left()}`)
  end)
  check("and not after that", before > 3 and close(left(), before), `{before}, then {left()}`)
  wait(before + 0.1)
  UnitUseItemPoint(hero, wand, 0, 0)
  wait(1)
  check("then he can use it again", casts == 2, casts)
end)

scene("bug 11: an item lends its spell again to a hero who died as a script taught it", function()
  local casts = 0
  event("effect", EVENT_PLAYER_UNIT_SPELL_EFFECT, GetSpellAbilityId)():on(function(code)
    if code == skyfall.code then casts += 1 end
  end)
  for _, back in { "revived", "an Ankh" } do
    local hero = Units.spawn("Hpal", me, at(0, 0), 0)
    local wand = UnitAddItemById(hero, FourCC(types.wand.id))
    local function has(): number return GetUnitAbilityLevel(hero, skyfall.code) end
    if back == "an Ankh" then UnitAddItemById(hero, FourCC("ankh")) end
    run("while he lives", function()
      Units.fell(hero):ends()
      Spells.teach(hero, skyfall, 3)
      wait(math.huge)
    end)
    wait(0.1)
    check(`{back}: the script's third`, has() == 3, has())
    KillUnit(hero)
    wait(0.3)
    if back == "revived" then ReviveHero(hero, 0, 0, false) end
    waitUntil(function() return Units.alive(hero) end)
    wait(0.3)
    check(`{back}: the item's first`, has() == 1, has())
    local before = casts
    UnitUseItemPoint(hero, wand, 400, 0)
    wait(1.2)
    check(`{back}: which it casts`, casts == before + 1, casts - before)
    UnitRemoveItem(hero, wand)
    check(`{back}: and nothing without it`, has() == 0, has())
  end
end)

scene("bug 12: a caster whom an Ankh will bring back falls where he is killed", function()
  local hero, grunt = Units.spawn("Hpal", me, at(0, 0), 0), Units.spawn("ogru", foe, at(700, 0))
  give(grunt, Units.paused, true)
  UnitAddItemById(hero, FourCC("ankh"))
  Spells.teach(hero, skyfall)
  wait(0.1)
  Spells.cast(hero, skyfall, at(600, 0))
  waitUntil(function() return GetUnitFlyHeight(hero) > 50 end, 0.02)
  KillUnit(hero)
  local x, life = GetUnitX(hero), GetWidgetLife(grunt)
  wait(1)
  check("he lies where he was killed", close(GetUnitX(hero), x), `{x}, then {GetUnitX(hero)}`)
  check("on the ground", close(GetUnitFlyHeight(hero), 0), GetUnitFlyHeight(hero))
  check("and hurts nobody", GetWidgetLife(grunt) >= life, `{life}, then {GetWidgetLife(grunt)}`)
end)

scene("bug 12: one whom an Ankh will bring back has fallen, and not died", function()
  local hero, log = Units.spawn("Hpal", me, at(0, 0)), {} :: {string}
  UnitAddItemById(hero, FourCC("ankh"))
  local function waits(when: string): ()
    run("death", function()
      Units.died(hero):wait()
      table.insert(log, `died, asked {when}`)
    end)
    run("fall", function()
      Units.fell(hero):wait()
      table.insert(log, `fell, asked {when}`)
    end)
  end
  waits "before"
  KillUnit(hero)
  wait(1)
  waits "while"
  waitUntil(function() return Units.alive(hero) end)
  wait(0.2)
  local all = table.concat(log, ", ")
  check("for whoever asks", all == "fell, asked before, fell, asked while", all)
end)

scene("bug 12: the code of a type plays again when an Ankh has brought him back", function()
  local hero, plays, going = Units.spawn("Hpal", me, at(0, 0)), {} :: {string}, 0
  UnitAddItemById(hero, FourCC("ankh"))
  local function lives(name: string): ()
    Units.lives("Hpal", function()
      table.insert(plays, name)
      going += 1
      atEnd(function() going -= 1 end)
      wait(math.huge)
    end)
  end
  lives "before"
  KillUnit(hero)
  wait(1)
  check("it is over while he lies there", going == 0, going)
  lives "while"
  waitUntil(function() return Units.alive(hero) end)
  wait(0.3)
  local all = table.concat(plays, ", ")
  check("also what is told then", all == "before, before, while", all)
end)

scene("bug 12: a hero whom an Ankh brings back is paused as before", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  UnitAddItemById(hero, FourCC("ankh"))
  give(hero, Units.paused, true)
  KillUnit(hero)
  waitUntil(function() return Units.alive(hero) end)
  wait(0.2)
  IssuePointOrder(hero, "move", 900, 0)
  wait(1)
  check("he stands", GetUnitX(hero) < 10, GetUnitX(hero))
end)

scene("bug 12: one who reincarnates falls and comes", function()
  local hero, log = Units.spawn("Hpal", me, at(0, 0)), {} :: {string}
  Spells.teach(hero, "AOre")
  Units.fell(hero):on(function() table.insert(log, "fell") end)
  Units.died(hero):on(function() table.insert(log, "died") end)
  Units.came(hero):on(function() table.insert(log, "came") end)
  wait(0.1)
  KillUnit(hero)
  waitUntil(function() return Units.alive(hero) end)
  wait(0.2)
  check("and has not died", table.concat(log, ", ") == "fell, came", table.concat(log, ", "))
end)

scene("bug 13: where one death brings the next, each is told", function()
  local row, told, living = {} :: {unit}, 0, 0
  Units.lives("hfoo", function()
    living += 1
    atEnd(function() living -= 1 end)
    wait(math.huge)
  end)
  for i = 1, 60 do row[i] = Units.spawn("hfoo", foe, at(50 * i - 1500, 0)) end
  Units.died():on(function()
    told += 1
    local next = own(CreateGroup(), DestroyGroup)
    GroupAddUnit(next, row[told + 1])
    ForGroup(next, function() KillUnit(GetEnumUnit()) end)
  end)
  KillUnit(row[1])
  wait(1.5)
  check("all of them", told == 60, told)
  check("and the code of each is over", living == 0, living)
end)

scene("bug 14: each blank ability has an order of its own", function()
  for _, target in { "n", "u", "p" } do
    for i = 1, 4 do
      local id = `M{target}0{i}`
      local name = (object.open(id) :: any).baseOrderID_Ncl6
      check(`{id} has one`, OrderId2String(OrderId(name)) == name, OrderId2String(OrderId(name)))
    end
  end
end)

scene("bug 15: a tower whose upgrade is called off had its code all the time", function()
  local log = types.log
  while #log > 0 do table.remove(log) end
  local tower = Units.spawn(types.low, me, at(0, 0))
  wait(0.2)
  check("it takes the order", IssueImmediateOrderById(tower, FourCC(types.tall.id)))
  wait(1)
  IssueImmediateOrderById(tower, 851976) -- cancel
  wait(0.3)
  check("it was a low one", table.concat(log, " ") == "low", table.concat(log, " "))
end)

scene("bug 15: the code of a building begins when it stands", function()
  SetPlayerState(me, PLAYER_STATE_RESOURCE_GOLD, 500)
  SetPlayerState(me, PLAYER_STATE_RESOURCE_LUMBER, 500)
  local worker, begun, stands = Units.spawn("hpea", me, at(0, 0)), false, false
  event("laid", EVENT_PLAYER_UNIT_CONSTRUCT_START, GetTriggerUnit)():on(function(barracks)
    own(barracks, Units.remove)
    wait(1)
    check("not while it is built", not begun)
    UnitSetConstructionProgress(barracks, 99)
    wait(math.huge)
  end)
  local done = event("done", EVENT_PLAYER_UNIT_CONSTRUCT_FINISH, GetTriggerUnit)
  done():on(function() stands = true end)
  Units.lives("hbar", function() begun = true end)
  check("he takes the order", IssueBuildOrderById(worker, FourCC("hbar"), 400, 0))
  race(function() waitUntil(function() return stands end) end, function() wait(20) end)
  wait(0.2)
  check("but then", stands and begun)
end)

scene("bug 17: a kind of frame that all would see, that closes the game or isn't there", function()
  for _, kind in { "SIMPLESTATUSBAR", "CONTROL", "DIALOG", "BACKDORP" } do
    local s = run("a panel", function()
      Panels.show(me, { wide = 0.1, high = 0.05, parts = { { kind = kind } } })
      wait(math.huge)
    end)
    wait(0.3)
    local told = errors()
    check(`{kind} is told once`, #told == 1 and told[1]:find(kind) ~= nil, told[1])
    stop(s)
  end
end)

scene("bug 18: the damage of one who has only his second attack on", function()
  local tree, on = Units.spawn("etrp", me, at(0, 0)), UNIT_WEAPON_BF_ATTACKS_ENABLED
  local first, second = BlzGetUnitWeaponBooleanField(tree, on, 0),
    BlzGetUnitWeaponBooleanField(tree, on, 1)
  check("his second attack is on alone", second and not first)
  local base = BlzGetUnitBaseDamage(tree, 1)
  check("his damage is that of it", get(tree, Units.damage) == base, get(tree, Units.damage))
  multiply(tree, Units.damage, 2)
  check("and can be doubled", get(tree, Units.damage) == 2 * base, get(tree, Units.damage))
  local bonus = BlzGetUnitAbility(tree, FourCC("ADN5"))
  local by = BlzGetAbilityIntegerLevelField(bonus, ABILITY_ILF_ATTACK_BONUS, 0)
  check("which adds as much again", by == base, by)
  IssueImmediateOrder(tree, "unroot")
  wait(5)
  base = BlzGetUnitBaseDamage(tree, 0)
  check("he walks, with his first", get(tree, Units.damage) == 2 * base, get(tree, Units.damage))
end)

scene("bug 19: an item's code goes on when the hero puts it on", function()
  local hero, begun, ended = Units.spawn("Hpal", me, at(0, 0)), 0, 0
  for _, bag in { "AEqu", "AIni" } do UnitAddAbility(hero, FourCC(bag)) end -- what gives a bag
  Items.carried("erbg", function()
    begun += 1
    atEnd(function() ended += 1 end)
    wait(math.huge)
  end)
  local gloves = UnitAddItemById(hero, FourCC("erbg"))
  wait(0.1)
  UnitEquipItem(hero, gloves)
  wait(0.1)
  check("he wears them", IsItemEquipped(gloves))
  check("the code goes on", begun == 1 and ended == 0, `{begun} begun, {ended} ended`)
  UnitUnequipItem(hero, gloves)
  wait(0.1)
  check("and when he takes them off", begun == 1 and ended == 0, `{begun} begun, {ended} ended`)
  UnitRemoveItem(hero, gloves)
  wait(0.1)
  check("until he drops them", ended == begun, `{begun} begun, {ended} ended`)
end)

scene("bug 20: a glide of one who is beyond the map's edge already", function()
  local function closed(x: number): boolean
    return IsTerrainPathable(x, 0, PATHING_TYPE_FLYABILITY)
  end
  local edge = 0
  while not closed(edge) do edge += 32 end
  local u = Units.spawn("hfoo", me, at(0, 0))
  SetUnitX(u, edge + 100)
  Moves.glide(u, at(edge + 1000, 0), 0.5)
  check("he goes no farther out", GetUnitX(u) <= edge + 101, GetUnitX(u) - edge)
  Moves.glide(u, at(edge - 500, 0), 0.5)
  check("and can come in", GetUnitX(u) < edge, GetUnitX(u) - edge)
end)

scene("bug 21: a part of a panel that fades keeps its own alpha", function()
  local fade, glass: framehandle = 0, nil :: any
  Panels.show(me, { wide = 0.1, high = 0.05,
    sees = { { set = BlzFrameSetAlpha, to = function() return fade end } },
    parts = { { wide = 0.1, high = 0.02, sees = {
      { set = BlzFrameSetAlpha, to = 140 },
      { set = function(f: framehandle) glass = f end, to = 1 },
    } } },
  })
  local function alpha(): string?
    return ask(me, function() return tostring(BlzFrameGetAlpha(glass)) end)
  end
  wait(0.1)
  local first = alpha()
  check("it has its own at first", first == "140", first)
  fade = 255
  wait(0.2)
  local last = alpha()
  check("and when the panel has faded in", last == "140", last)
end)

scene("bug 22: the target of a spell on items is an item for the game's functions too", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  local claws = own(CreateItem(FourCC("ratc"), 200, 0), RemoveItem)
  Spells.teach(hero, types.fetch)
  check("he takes the order", Spells.cast(hero, types.fetch, claws))
  race(function() waitUntil(function() return UnitHasItem(hero, claws) end) end,
    function() wait(3) end)
  check("he has fetched them", UnitHasItem(hero, claws))
end)

scene("bug 23: the point of a spell on a unit that walks is where the unit is", function()
  local hero, u = Units.spawn("Hpal", me, at(0, 0)), Units.spawn("hfoo", foe, at(300, -300))
  Spells.teach(hero, types.aim)
  IssuePointOrder(u, "move", 300, 900)
  wait(0.3)
  local before, off = #types.casts, 999
  check("he takes the order", Spells.cast(hero, types.aim, u))
  race(function()
    waitUntil(function() return #types.casts > before end, 0.02)
    off = Places.distance(types.casts[#types.casts].cast.point, u)
  end, function() wait(3) end)
  check("the point is at its feet", off < 20, off)
end)

scene("bug 24: a click counts for the panel that was clicked, not for the next one", function()
  local sold: {string}, buttons: {framehandle} = {}, {}
  local function sells(what: string): ()
    Panels.show(me, {
      kind = "GLUETEXTBUTTON", from = "ScriptDialogButton", wide = 0.1, high = 0.03,
      text = "Buy the " .. what, click = function() table.insert(sold, what) end,
      sees = { { set = function(f: framehandle) buttons[#buttons + 1] = f end, to = 1 } },
    })
    wait(0.2)
  end
  run("the sword", function()
    sells "sword"
    BlzFrameClick(buttons[1]) -- the game tells of it a moment later
  end)
  wait(0.2)
  run("the crown", function()
    sells "crown"
    wait(0.3)
  end)
  wait(0.5)
  check("nobody has clicked on the crown", #sold == 0, table.concat(sold, ", "))
  wait(2.2)
  run("the ring", function()
    sells "ring"
    BlzFrameClick(buttons[3])
    wait(math.huge)
  end)
  wait(3) -- a busy computer is late to tell of a click
  local again = buttons[3] == buttons[1] or buttons[3] == buttons[2]
  check("a button that has rested is used again", again and buttons[1] ~= buttons[2])
  check("and clicked", table.concat(sold, ", ") == "ring", table.concat(sold, ", "))
end)

scene("bug 25: a unit that is removed as a blow fells it leaves no body", function()
  for _, tough in { false, true } do
    local by, decoy: unit, ends = Units.spawn("hfoo", me, at(100, 0)), nil :: any, 0
    Units.died():on(function() ends += 1 end)
    run("a decoy", function()
      decoy = Units.spawn("Hpal", foe, at(0, 0))
      if tough then UnitAddItemById(decoy, FourCC("ankh")) end
      Combat.hurt(decoy):wait() -- the first hit ends it
    end)
    local heard = 0
    run("waits", function()
      Units.died(decoy):wait()
      heard += 1
    end)
    more.strike(by, decoy, 9999)
    check("it does not live", not Units.alive(decoy))
    wait(0.3)
    check("and nothing of it is left", GetUnitTypeId(decoy) == 0, GetUnitName(decoy))
    check("who waited has heard it, and nobody hears of a death", heard == 1 and ends == 0, ends)
  end
end)

scene("bug 26: a unit that is there for a moment only is gone for who waits", function()
  local mage, waited, ended = Units.spawn("Hamg", me, at(0, 0)), false, false
  local summoned = event("summoned", EVENT_PLAYER_UNIT_SUMMON, GetSummonedUnit)
  Spells.teach(mage, witch)
  summoned():on(function(u)
    run("ends", function()
      atEnd(function() ended = true end)
      Units.fell(u):ends()
      wait(math.huge)
    end)
    run("gone", function()
      wait(0.02)
      IssueImmediateOrder(u, "stop") -- which the World Editor's trigger removes her for: see bug 1
    end)
    Units.died(u):wait()
    waited = true
  end)
  wait(0.1)
  check("he calls her", IssueImmediateOrder(mage, "waterelemental"))
  wait(2)
  check("wait goes on", waited)
  check("ends ends", ended)
end)

scene("bug 27: a function that gives nil shows nothing", function()
  local name: string?, icon: string? = "Uther", "UI\\Widgets\\EscMenu\\Human\\blank-background.blp"
  local f: framehandle, asked = nil :: any, 0
  local function picture(): string?
    asked += 1
    return icon
  end
  Panels.show(me, { wide = 0.2, high = 0.05, texture = picture, parts = {
    { kind = "TEXT", wide = 0.1, high = 0.02, text = function() return name end,
      sees = { { set = function(frame: framehandle) f = frame end, to = 1 } } },
  } })
  wait(0.2)
  name, icon = nil, nil -- nobody is chosen any more
  wait(0.2)
  local seen = ask(me, function() return BlzFrameGetText(f) end)
  check("no text", seen == "", seen)
  check("and no error", #errors() == 0)
  local function times(): number
    return tonumber(ask(me, function() return tostring(asked) end) or "") or 0
  end
  local before = times()
  wait(0.5)
  local since = times() - before
  check("and it is asked further on", since > 2, since)
end)

scene("bug 28: what is gone has no place", function()
  local u = Units.spawn("hfoo", foe, at(800, 800))
  local item = CreateItem(FourCC("ratc"), 800, 0)
  local tree = CreateDestructable(FourCC("LTlt"), 896, 640, 0, 1, 0)
  local body = Units.spawn("hfoo", foe, at(0, 0))
  Units.remove(u)
  RemoveItem(item)
  RemoveDestructable(tree)
  KillUnit(body)
  wait(0.1)
  local near: {unit} = {}
  for _, what in ipairs({ u, item, tree } :: {any}) do
    run("asks", function() near = Units.near(what, 300) end)
    local told = errors()
    check("that is told", #told == 1 and told[1]:find("is gone") ~= nil, told[1])
  end
  check("nobody stands near it", #near == 0, #near)
  check("a body in the middle has its place", Places.distance(body, at(0, 0)) < 1)
end)

scene("bug 30: a round that is over pays for nobody", function()
  local paid, chests = 0, 0
  local round = run("a round", function()
    run("bounty", function()
      each(function() return Units.near(at(0, 0), 900) end):run("of one", function(u)
        Units.died(u):wait()
        paid += 10
        detach("a chest", function()
          wait(0.1)
          chests += 1
        end)
      end)
      wait(math.huge)
    end)
    for i = 1, 3 do Units.spawn("hfoo", foe, at(i * 100, 0)) end
    wait(math.huge)
  end)
  wait(0.5)
  stop(round) -- the time is up
  check("nobody was killed, so nothing is paid", paid == 0, paid)
  wait(0.5)
  check("and nothing of the round goes on", chests == 0, chests)
end)

scene("bug 32: the code of a unit, an item and a spell hears of the death", function()
  local boss, item, spell, goes, gone = 0, 0, 0, 0, 0
  Units.lives("ogru", function(u)
    Units.died(u):on(function(d) if d.killer then boss += 1 end end)
    run("waits", function()
      if Units.died(u):wait().killer then goes += 1 else gone += 1 end
    end)
  end)
  Items.carried("ratc", function(u) Units.died(u):on(function() item += 1 end) end)
  local begun, old = false, skyfall.cast
  atEnd(function() skyfall.cast = old end)
  skyfall.cast = function(c)
    begun = true
    Units.died(c.caster):on(function() spell += 1 end)
    wait(1)
  end
  local orc, hero = Units.spawn("ogru", foe, at(0, 400)), Units.spawn("Hpal", me, at(0, 0))
  UnitAddItemById(hero, FourCC("ratc"))
  Spells.teach(hero, skyfall)
  Spells.cast(hero, skyfall, at(200, 0))
  waitUntil(function() return begun end)
  UnitDamageTarget(hero, orc, 9999, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, nil)
  KillUnit(hero)
  wait(0.1)
  check("the code of a type", boss == 1, boss)
  check("and what waits in it", goes == 1, goes)
  check("the code of an item", item == 1, item)
  check("the code of a spell", spell == 1, spell)
  Units.remove(Units.spawn("ogru", foe, at(0, 400)))
  check("who waits hears of one that is removed, and of no killer", gone == 1 and goes == 1, gone)
  check("and `on` doesn't", boss == 1, boss)
end)

scene("bug 33: a new spell in the open game has no more ranks than it says", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  BlzSetUnitMaxMana(hero, 500)
  SetUnitState(hero, UNIT_STATE_MANA, 500)
  Spells.teach(hero, nova, 5)
  local function has(): number return GetUnitAbilityLevel(hero, nova.code) end
  check("the last of its three", has() == 3, has())
  wait(0.1)
  for _ = 1, 3 do
    Spells.cast(hero, nova)
    wait(0.6)
  end
  check("it is cast once", #novas == 1 and novas[1] == 3, #novas)
  local mana = GetUnitState(hero, UNIT_STATE_MANA)
  check("it costs 50", mana > 445 and mana < 460, mana)
  local cools = BlzGetUnitAbilityCooldownRemaining(hero, nova.code)
  check("and is ready in 9 seconds", cools > 5 and cools < 9, cools)
  SetUnitAbilityLevel(hero, nova.code, 5)
  wait(0.2)
  check("also when the map sets the rank", has() == 3, has())
end)

scene("bug 34: a code that no type has is told", function()
  local ok, why = pcall(function() Units.lives("hfo0", function() end) end)
  check("of a unit", not ok and tostring(why):find("hfo0") ~= nil, why)
  ok, why = pcall(function() Items.carried("ratx", function() end) end)
  check("of an item", not ok and tostring(why):find("ratx") ~= nil, why)
end)

scene("bug 37: whether a panel can be seen is not read on every computer", function()
  local bag: framehandle = nil :: any
  Panels.show(me, { wide = 0.1, high = 0.1, text = "bag", sees = {
    { set = function(f: framehandle) bag = f end, to = 1 },
  } })
  wait(0.3)
  check("its text is refused", not pcall(BlzFrameGetText, bag))
  check("and so is whether it can be seen", not pcall(BlzFrameIsVisible, bag))
end)

scene("bug 38: a hit is what plus adds, and then times", function()
  local a, b = Units.spawn("hfoo", me, at(0, 0)), Units.spawn("hfoo", foe, at(200, 0))
  for _, u in ipairs { a, b } do give(u, Units.paused, true) end
  Combat.hit(b):on(function(h) h.times *= 2 end)
  Combat.hit(b):on(function(h) h.plus += 10 end)
  local life = GetWidgetLife(b)
  UnitDamageTarget(a, b, 20, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, nil)
  check("20 and 10, twice", close(life - GetWidgetLife(b), 60), life - GetWidgetLife(b))
end)

scene("bug 38: directions, and a region beside the middle of the map", function()
  local right, up = Places.around(at(10, 20), 100, 0), Places.around(at(10, 20), 100, 90)
  check("0 is to the right", close(right.x, 110) and close(right.y, 20), right.x)
  check("90 is up", close(up.x, 10) and close(up.y, 120), up.y)
  local camp = own(Rect(100, -300, 500, -100), RemoveRect)
  local far = Places.distance(at(800, -200), camp)
  check("the way to its edge", close(far, 300), far)
  Units.spawn("hfoo", me, at(480, -280))
  Units.spawn("hfoo", me, at(620, -200))
  check("who is in it", #Units.near(camp, 0) == 1, #Units.near(camp, 0))
end)

scene("bug 38: code that comes later plays for what is there, and nothing else", function()
  local a, b = Units.spawn("hfoo", me, at(0, 0)), Units.spawn("Hpal", me, at(200, 0))
  UnitAddItemById(b, FourCC("ratc"))
  wait(0.2)
  local one, two = 0, 0
  Units.lives("hfoo", function(u) one += if u == a then 1 else 100 end)
  Items.carried("ratc", function(u) two += if u == b then 1 else 100 end)
  check("once for the unit", one == 1, one)
  check("once for the item", two == 1, two)
end)

scene("bug 38: what a hero wears counts again when he comes back", function()
  local hero, goes = Units.spawn("Hpal", me, at(0, 0)), 0
  for _, a in { "AEqu", "AIni" } do UnitAddAbility(hero, FourCC(a)) end -- lets him wear things
  Items.carried("erbg", function()
    goes += 1
    atEnd(function() goes -= 1 end)
    wait(math.huge)
  end)
  local gloves = UnitAddItemById(hero, FourCC("erbg"))
  UnitEquipItem(hero, gloves)
  wait(0.3)
  KillUnit(hero)
  wait(2)
  check("not while he is dead", goes == 0, goes)
  ReviveHero(hero, 0, 0, false)
  wait(0.3)
  check("then again, as he wears it", IsItemEquipped(gloves) and goes == 1, goes)
end)

scene("bug 38: a frame is where it says, and as large", function()
  local box: framehandle, text: framehandle, gap: framehandle = nil :: any, nil :: any, nil :: any
  Panels.show(me, { x = 0.1, y = 0.05, wide = 0.3, high = 0.2,
    sees = { { set = function(f: framehandle) box = f end, to = 1 } }, parts = {
      { x = 0.02, y = 0.03, wide = 0.1, high = 0.012, text = "a",
        sees = { { set = function(f: framehandle) text = f end, to = 1 } } },
      { sees = { { to = 1, set = function(f: framehandle) -- from the one's corner to the other's
        gap = f
        BlzFrameClearAllPoints(f)
        BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_TOPLEFT, 0, 0)
        BlzFrameSetPoint(f, FRAMEPOINT_BOTTOMRIGHT, text, FRAMEPOINT_TOPLEFT, 0, 0)
      end } } },
    } })
  wait(0.8) -- the game knows a size a little later
  local function size(f: framehandle): string
    return ask(me, function()
      return ("%.3f by %.3f"):format(BlzFrameGetWidth(f), BlzFrameGetHeight(f))
    end) or ""
  end
  check("its size", size(box) == "0.300 by 0.200", size(box))
  check("its place", size(gap) == "0.020 by 0.030", size(gap))
end)

scene("bug 38: nobody sees another player's panel", function()
  local console = BlzGetFrameByName("ConsoleUIBackdrop", 0)
  local function seen(): number
    return tonumber(ask(me, function()
      local count = 0
      for i = 0, BlzFrameGetChildrenCount(console) - 1 do
        if BlzFrameIsVisible(BlzFrameGetChild(console, i)) then count += 1 end
      end
      return tostring(count)
    end) or "") or 0
  end
  local before = seen()
  Panels.show(foe, { wide = 0.1, high = 0.05 })
  wait(0.2)
  check("not this one", seen() == before, seen() - before)
  Panels.show(me, { wide = 0.1, high = 0.05 })
  wait(0.2)
  check("but one's own", seen() == before + 1, seen() - before)
end)
