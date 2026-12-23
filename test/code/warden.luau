-- The Iron Warden calls helpers, and below half his life he burns the ground and rages.
-- When he falls, all of it is gone.
local Places, Units = require "@places", require "@units"
local effect, place = Places.effect, Places.of
local armor, spawn, speed = Units.armor, Units.spawn, Units.speed
local more = require "more"

local FIRE = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrikeEmbers.mdl"
local warden = { helpersEvery = 20, fireEvery = 8, fireLasts = 5 } -- the scenes change these

local function burn(by: unit, spot: Places.Point): ()
  run("fire", function()
    for i = 1, 10 do effect(FIRE, Places.around(spot, 150, i * 36)) end
    each(function() return more.foes(by, 220, spot) end):run("burning", function(who)
      while true do
        more.strike(by, who, 15)
        wait(0.5)
      end
    end)
    wait(warden.fireLasts)
  end)
end

warden.type = object.unit {
  id = "o000", from = "ogru", name = "Iron Warden",
  hitPointsMaximumBase = 1200, defenseBase = 3, speedBase = 240,
  scalingValue = 1.6, acquisitionRange = 900,
}

Units.lives(warden.type, function(boss)
  run("helpers", function()
    while true do
      wait(warden.helpersEvery)
      for i = 1, 3 do spawn("opeo", GetOwningPlayer(boss), Places.around(boss, 200, i * 120)) end
    end
  end)
  waitUntil(function() return GetWidgetLife(boss) < BlzGetUnitMaxHP(boss) / 2 end)
  multiply(boss, speed, 1.4)
  give(boss, armor, 5)
  while true do
    burn(boss, place(boss))
    wait(warden.fireEvery)
  end
end)

return warden
