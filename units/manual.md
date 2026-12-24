# Units

Making and finding units, what those of a type do, and the numbers that they have. It needs
`places`.

```lua
local Places, Units = require "@places", require "@units"

local boss = Units.spawn("ogru", Player(1), Places.at(400, 0))
give(boss, Units.armor, 5)
Units.died(boss):wait()
for _, u in ipairs(Units.near(boss, 600)) do SetWidgetLife(u, BlzGetUnitMaxHP(u)) end
```

| Name | |
|---|---|
| `Units.spawn(type, player, where, facing?)` | Makes a unit that is there as long as the script |
| `Units.remove(unit)` | Takes a unit away. Who waits for its death hears it |
| `Units.alive(unit)` | Whether it lives. False for one that is removed |
| `Units.near(where, radius, which?)` | The living units there, or some of them, by `which(unit)` |
| `Units.lives(type, body)` | Plays `body(unit)` for each unit of the type while it lives |
| `Units.died(unit?, by?)` | A unit dies. Gives `unit` and `killer` |
| `Units.came(unit?)` | A unit comes to life: new, revived, or as another type. Gives the unit |

A type is a code such as `"hfoo"`, or one that `object.unit` made. A `where` is a point, a unit, an
item or a region: for all units in a region the radius is 0. A unit that is dead or removed already
has died, for `wait` and `ends`. One that something else removes, such as a trigger of the World
Editor's, has died within 0.1 seconds.

## The code of a type

```lua
local Units = require "@units"

local warden = object.unit { id = "o000", from = "ogru", name = "Iron Warden", defenseBase = 3 }

Units.lives(warden, function(boss)
  waitUntil(function() return GetWidgetLife(boss) < BlzGetUnitMaxHP(boss) / 2 end)
  multiply(boss, Units.speed, 1.4)
end)
return warden
```

It plays for every unit of the type, also one that was trained, summoned or placed in the World
Editor, and again when a hero comes back. For those that the game makes it begins within 0.1
seconds. What it makes stays until the unit dies or turns into another type, not only until it
returns. An image has the looks alone, and no code.

## Numbers

For `give`, `multiply` and `get`:

| Name | |
|---|---|
| `Units.armor` | With what the game itself adds |
| `Units.damage` | What an attack deals, without its dice |
| `Units.speed` | How fast it walks |
| `Units.attackSpeed` | 1 is usual, 1.5 half as fast again |
| `Units.size` | How large it is drawn: 1 is usual |
| `Units.height` | How much higher above the ground it is than usual |
| `Units.paused`, `Units.invulnerable`, `Units.hidden` | On while any script gives `true` |

They stay on a unit that turns into another type, and on a hero who dies and comes back. The game's
functions for them, `CreateUnit` and `RemoveUnit` are this module's: a map that has it is told what
to use instead.
