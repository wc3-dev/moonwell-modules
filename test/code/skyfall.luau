-- Leaps to a point, and hurts and dazes whoever stands there.
local Units, Spells, Moves = require "@units", require "@spells", require "@moves"
local paused, speed = Units.paused, Units.speed
local spell = Spells.spell
local more = require "more"

local DAMAGE = { 150, 225, 300 }

return spell {
  id = "A100", name = "Skyfall", icon = "BTNStomp", hotkey = "D", button = { 2, 1 },
  target = "point", ranks = 3, range = { 700, 800, 900 }, area = 250,
  mana = { 50, 60, 70 }, cooldown = { 6, 5, 4 },
  tip = {
    "Leap to a point: 150 damage.", "Leap to a point: 225 damage.", "Leap to a point: 300 damage.",
  },

  cast = function(c)
    local caster = c.caster
    give(caster, paused, true)
    SetUnitAnimation(caster, "attack slam")
    wait(0.12)
    Moves.glide(caster, c.point, 0.48, 110)
    more.flash("Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl", caster)
    for _, foe in more.foes(caster, 250) do
      more.strike(caster, foe, DAMAGE[c.rank])
      detach("dazed", function()
        multiply(foe, speed, 0.5)
        wait(1)
      end)
    end
  end,
}
