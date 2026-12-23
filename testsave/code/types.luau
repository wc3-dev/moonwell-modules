-- One of each that has code, to see that it is played after a game is loaded too.
local Items, Spells = require "@items", require "@spells"
local Units = require "@units"

local types = {
  guard = object.unit { id = "h000", from = "hfoo", name = "Guard" },
  charm = object.item { id = "I000", from = "ratc", name = "Charm" },
  bolt = Spells.spell {
    id = "A000", name = "Bolt", target = "unit", range = 900, cooldown = 0,
    cast = function(c)
      UnitDamageTarget(c.caster, c.target, 40, false, true, ATTACK_TYPE_CHAOS,
        DAMAGE_TYPE_UNIVERSAL, nil)
    end,
  },
}
Units.lives(types.guard, function(u) give(u, Units.armor, 3) end)
Items.carried(types.charm, function(u) give(u, Units.armor, 7) end)
return types
