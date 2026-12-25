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
| `Units.fell(unit?)` | A unit dies, or lies there until an Ankh brings it back. Gives the unit |
| `Units.came(unit?)` | A unit comes to life: new, revived, or as another type. Gives the unit |

A type is a code such as `"hfoo"`, or one that `object.unit` made. A `where` is a point, a unit, an
item or a region: for all units in a region the radius is 0. A unit that is dead or removed already
has died, for `wait` and `ends`. One that something else removes, such as a trigger of the World
Editor's, has died within 0.1 seconds. One that an Ankh or Reincarnation brings back hasn't died for
the game: it fell, and comes again. `Units.alive` is false while it lies there.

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
seconds, and for a building when it stands: one that is being upgraded is still the old one. An
image has the looks alone, and no code.

What it makes stays until the unit falls or turns into another type, not only until it returns, and
what is to be done then goes into an `atEnd`. With `Units.died(boss):on(...)` it hears of a death
before that: enough to pay a reward, while longer work goes into a `detach`.

The game takes a unit for a hero if its code begins with a capital letter, and for no other reason.
So a copy of a hero needs a code such as `"H000"`, and a copy of any other unit one such as
`"h000"`.

## Numbers

For `give`, `multiply` and `get`:

| Name | |
|---|---|
| `Units.armor` | With what the game itself adds |
| `Units.damage` | What the first attack deals, without its dice and what the game's items add |
| `Units.speed` | How fast it walks. The game keeps that between 150 and 400, or as the map says |
| `Units.attackSpeed` | 1 is usual, 1.5 half as fast again |
| `Units.size` | How large it is drawn: 1 is usual |
| `Units.height` | How much higher above the ground it is than usual |
| `Units.paused`, `Units.invulnerable`, `Units.hidden` | On while any script gives `true` |

They stay on a unit that turns into another type, and on a hero who dies and comes back. The game's
functions for them, `CreateUnit` and `RemoveUnit` are this module's: a map that has it is told what
to use instead.
