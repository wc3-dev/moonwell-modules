-- What the items module promises.
local Places, Units, Combat = require "@places", require "@units", require "@combat"
local at = Places.at
local paused, spawn = Units.paused, Units.spawn
local hurt = Combat.hurt
local types = require "types"

local function close(a: number, b: number, by: number?): boolean
  return math.abs(a - b) <= (by or 0.05)
end

scene("an item plays its code for the unit that has it", function()
  local log = types.log
  local function said(what: string, now: string): ()
    local all = table.concat(log, " ")
    check(what, all == now, all)
    while #log > 0 do table.remove(log) end
  end
  local one, two = spawn("Hpal", Player(0), at(600, 600)), spawn("Hpal", Player(0), at(900, 600))
  local plain = BlzGetUnitArmor(one)
  local charm = own(CreateItem(FourCC(types.charm.id), 700, 700), RemoveItem)
  wait(0.1)
  said("nothing on the ground", "")
  UnitAddItem(one, charm)
  check("it gives what it has", close(BlzGetUnitArmor(one), plain + 4), BlzGetUnitArmor(one))
  UnitDropItemSlot(one, charm, 4)
  wait(0.2)
  said("one takes it, and moves it to another place", "Charm")
  UnitRemoveItem(one, charm)
  check("nothing is left of it", close(BlzGetUnitArmor(one), plain), BlzGetUnitArmor(one))
  said("one drops it", "ends")
  UnitAddItem(one, charm)
  UnitAddItem(two, charm)
  said("from hand to hand", "Charm ends Charm")
  KillUnit(two)
  wait(0.2)
  said("its owner dies", "ends")
  ReviveHero(two, 900, 600, false)
  wait(0.25)
  said("and comes back with it", "Charm")
  RemoveItem(charm)
  wait(0.2)
  said("it is removed", "ends")

  local potion = UnitAddItemById(one, FourCC(types.potion.id))
  SetWidgetLife(one, 50)
  wait(0.1)
  UnitUseItem(one, potion)
  wait(0.3)
  check("the potion is gone", GetItemTypeId(potion) == 0, GetItemTypeId(potion))
  said("a potion is drunk", "Potion ends")
  UnitAddItemById(one, FourCC(types.tome.id))
  wait(0.3)
  check("the tome is read", GetHeroLevel(one) == 2, GetHeroLevel(one))
  said("which is gone at once", "Tome ends")
end)

scene("an item casts a spell of the map's own", function()
  local hero, foe = spawn("Hpal", Player(0), at(0, 0)), spawn("hfoo", Player(1), at(500, 0))
  give(foe, paused, true)
  local scroll = UnitAddItemById(hero, FourCC(types.scroll.id))
  wait(0.1)
  UnitUseItemPoint(hero, scroll, 500, 0)
  local won = race(function() hurt(foe, hero):wait() end, function() wait(3) end)
  check("the spell plays", won == 1)
end)
