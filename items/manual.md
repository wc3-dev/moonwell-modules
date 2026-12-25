# Items

What the items of a type do for the unit that has them. It needs `units`.

```lua
local Items, Units = require "@items", require "@units"

local charm = object.item { id = "I000", from = "ratc", name = "Lucky Charm", goldCost = 200 }

Items.carried(charm, function(unit, item)
  give(unit, Units.armor, 3)
end)
return charm
```

| Name | |
|---|---|
| `Items.carried(type, body)` | Plays `body(unit, item)` while a living unit has one of the type |

What it gives stays until the unit drops the item, uses it up or falls, not only until it returns.
The code can hear of the unit's death before that, with `Units.died(unit)`. It plays again when a
hero comes back with the item, or another unit takes it. Items in a hero's bag and those that he
wears count too, and it goes on when he puts one on or takes it off. An image has the looks of its
hero's items alone.
