# Moves

Ways for a unit to go somewhere that the game does not have. It needs `places` and `units`.

```lua
local Moves, Places, Units = require "@moves", require "@places", require "@units"

run("leap", function()
  give(hero, Units.paused, true)
  Moves.glide(hero, Places.at(600, 0), 0.5, 120)
end)
```

| Name | |
|---|---|
| `Moves.glide(unit, where, seconds, arc?)` | Moves it in a line, or an arc so high, and waits |

A glide that is cut short leaves the unit where it is, on the ground, and one ends as the unit
falls. Two at once add up. It stops at the edge of the map, and a unit that is beyond that can only
come in. Nothing else stands in its way: `SetUnitPosition` puts a unit beside a tree that it came
down in.
