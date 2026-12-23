-- Flurry: every third hit that lands is followed by two more.
local Places, Units = require "@places", require "@units"
local distance, effect = Places.distance, Places.effect
local alive = Units.alive
local more = require "more"

local TRAIL = "Abilities\\Weapons\\PhoenixMissile\\Phoenix_Missile_mini.mdl"

return function(u: unit, struck: () -> ()): ()
  while true do
    for _ = 1, 2 do more.landed(u) end
    race(function()
      give(u, more.alternate, true) -- before the game picks the next swing's animation
      more.swing(nil, u):wait()
      local from = now()
      effect(TRAIL, u, "weapon")
      local target = more.landed(u).target
      -- the follow-ups keep the swing's own speed
      local pace = math.min(5, math.max(0.2, (now() - from) / 0.33))
      for _, pause in { 0.39, 0.32 } do
        wait(pause * pace)
        if not alive(target) or distance(u, target) > 250 then return end
        more.strike(u, target, BlzGetUnitBaseDamage(u, 0) * 0.5)
        struck()
      end
    end, function() more.ordered(u):wait() end)
  end
end
