-- Object data and code of every kind, for the scenes.
local Items, Places = require "@items", require "@places"
local Spells, Units = require "@spells", require "@units"
local skyfall = require "skyfall"
local armor = Units.armor

local types = {
  log = {} :: {string}, casts = {} :: {{ cast: Spells.Cast, here: Places.Point }},
}
local function says(word: string): () table.insert(types.log, word) end

types.guard = object.unit {
  id = "h000", from = "hfoo", name = "Gate Guard", hitPointsMaximumBase = 300, collisionSize = 40,
}
Units.lives(types.guard, function(u)
  give(u, armor, 4)
  atEnd(function() says "ends" end)
  says "begins"
end)

types.bark = object.ability {
  id = "A000", from = "AHad", name = "Bark", levels = 1, armorBonus_Had1 = 7, areaOfEffect = 300,
}

-- a unit that can come to life in every way that the game has
local function tougher(u: unit): () give(u, armor, 4) end
types.recruit = object.unit {
  id = "h002", from = "hfoo", name = "Recruit",
  buildTime = 1, goldCost = 0, lumberCost = 0, foodCost = 0,
}
Units.lives(types.recruit, tougher)
types.camp = object.unit { id = "h001", from = "hbar", name = "Camp", unitsTrained = "h002" }
types.call = object.ability {
  id = "A001", from = "AHwe", name = "Call", levels = 1, manaCost = 0, summonedUnitType = "h002",
}
types.captain = object.unit { id = "H000", from = "Hpal", name = "Captain" }
Units.lives(types.captain, tougher)

types.broken = object.unit { id = "h003", from = "hfoo", name = "Broken" }
Units.lives(types.broken, function(u)
  give(u, armor, 4)
  wait(0.1)
  error("in its code")
end)

-- a tower that turns into another one, with code of its own
types.tall = object.unit {
  id = "h005", from = "hgtw", name = "Tall Tower", defenseBase = 5, requirements = "",
  goldCost = 0, lumberCost = 0,
}
Units.lives(types.tall, function(u)
  give(u, armor, 2)
  says "tall"
end)
types.low = object.unit {
  id = "h004", from = "hwtw", name = "Low Tower", defenseBase = 1, upgradesTo = types.tall.id,
}
Units.lives(types.low, function(u)
  give(u, armor, 4)
  atEnd(function() says "no more" end)
  says "low"
end)

-- items: a charm, one that is used up, one that works as it is taken and one that casts a spell
types.charm = object.item { id = "I001", from = "ratc", name = "Charm" }
types.potion = object.item { id = "I002", from = "phea", name = "Potion" }
types.tome = object.item { id = "I003", from = "tkno", name = "Tome" }
types.scroll = object.item { id = "I004", from = "phea", name = "Scroll", abilities = skyfall.id }
for _, what in ipairs { types.charm, types.potion, types.tome, types.scroll } do
  Items.carried(what, function(u, i)
    give(u, armor, 4)
    atEnd(function() says "ends" end)
    says(GetItemName(i))
  end)
end

-- items that lend a spell and stay: a lamp and a pair of gloves the Paladin's own light
types.wand = object.item {
  id = "I005", from = "phea", name = "Wand", abilities = skyfall.id, perishable = false,
  numberOfCharges = 0,
}
types.lamp = object.item { id = "I006", from = "phea", name = "Lamp", abilities = "AHhb" }
types.gloves = object.item { id = "I007", from = "erbg", name = "Gloves", abilities = "AHhb" }

-- spells on a unit and on nothing: skyfall is one on a point
local function casts(c: Spells.Cast): ()
  table.insert(types.casts, { cast = c, here = Places.of(c.caster) })
end
types.aim = Spells.spell { id = "A101", name = "Aim", target = "unit", range = 600, cast = casts }
types.shout = Spells.spell { id = "A102", name = "Shout", target = "none", cast = casts }
types.pick = Spells.spell {
  id = "A103", name = "Pick", target = "unit", cast = casts,
  fields = { targetsAllowed = "item,tree" },
}
types.far = Spells.spell { id = "A104", name = "Far", target = "point", cast = casts }
types.fetch = Spells.spell {
  id = "A105", name = "Fetch", target = "unit", fields = { targetsAllowed = "item" },
  cast = function(c) UnitAddItem(c.caster, c.target) end,
}

return types
