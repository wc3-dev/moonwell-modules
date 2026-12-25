# Places

Where things are, how far apart, and models that are shown somewhere. It needs no other module.

```lua
local Places = require "@places"

local camp = Rect(-300, -300, 300, 300) -- or one that you drew in the World Editor: gg_rct_Camp
if Places.distance(hero, camp) == 0 then print("he is in the camp") end
Places.effect("Abilities\\Spells\\Human\\InnerFire\\InnerFireTarget.mdl", hero, "overhead")
local beside = Places.around(hero, 200, 90) -- 200 above him on the map
```

A `where` is a point, a unit, an item, or a region: its type is `Places.Where`.

| Name | |
|---|---|
| `Places.at(x, y)` | A point, which is just `{ x = x, y = y }`: its type is `Places.Point` |
| `Places.of(where)` | The point where something is: the middle of a region |
| `Places.distance(where, where)` | How far apart two are: to a region it is the way to its edge |
| `Places.around(where, far, degrees)` | The point so far off in a direction: 0 is right, 90 up |
| `Places.effect(model, where, attach?)` | Shows a model, on a unit at its `"weapon"` or `"chest"` |
| `Places.box(where)` | The middle's x and y, and half the width and height of a region |

An item that a unit carries is for the game where it lay before: ask for the place of the unit. And
a unit aboard a transport is where it got in, for as long as `IsUnitLoaded(unit)` is true.
What is gone, such as a unit that was removed, has no place: to ask for it is an error. So keep
`Places.of(unit)` from before, or ask `Units.alive` first.
