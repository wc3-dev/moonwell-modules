# Spells

Abilities that do what your code says. It needs `places` and `units`.

```lua
local Places, Spells, Units = require "@places", require "@spells", require "@units"

return Spells.spell {
  id = "A100", name = "Firestorm", icon = "BTNFire", hotkey = "D", button = { 2, 1 },
  target = "point", ranks = 3, range = { 700, 800, 900 }, area = 250, mana = 50, cooldown = 6,
  tip = "Burns whoever stands there.",
  cast = function(c)
    Places.effect("Abilities\\Spells\\Human\\FlameStrike\\FlameStrike1.mdl", c.point)
    wait(0.5)
    for _, foe in Units.near(c.point, 250) do KillUnit(foe) end
  end,
}
```

| Name | |
|---|---|
| `Spells.spell(data)` | Makes a spell, in a file of `code/` that is not `main.luau` |
| `Spells.teach(unit, spell, rank?)` | Gives a unit the spell as long as the script lasts |
| `Spells.cast(unit, spell, where?)` | Orders a unit to cast it. False if the game refuses |

A spell needs `id`, `name`, `target` (`"none"`, `"point"` or `"unit"`) and `cast`, a script that
also ends as the caster falls: what is to outlast it, start with `detach`. It gets `caster`,
`point` and `rank`, and `target` if the spell is one on a unit: `point` is where that is by then.
What has ranks takes one value for all of them, or a list, of which a spell without `ranks` has the
first. A `button` is one of 4 by 3 places, from `{ 0, 0 }` to `{ 3, 2 }`. Any other field of the
ability goes into `fields = {}`, by its name in the World Editor.
With `fields = { targetsAllowed = "item,tree" }` the `target` is an item or a tree.

`teach` also gives an ability that `object.ability` made, or one of the game's by its code. A rank
above the last one counts as the last. When scripts give a unit several ranks the highest counts,
also over that of an item. What a hero learns meanwhile raises it, and stays when the scripts are
over. A spell that is gone and taught again is ready at once. An item casts a spell with
`abilities = storm.id`, but `Spells.cast` finds only one that the unit has itself. A spell can't
cast itself (autocast): copy one of the game's that does, by `object.ability`.

A new or changed spell can be used in the open game at once: it has blank abilities for four new
ones of each target. Only another `hotkey`, the circle that shows an `area` and something else in
`fields` need the game opened again. So do more `ranks` or another `target` for whoever has the
spell by his type, a skill point or an item.

The game knows a spell by its code, `spell.code`, and by its order, `spell.order`. A unit casts all
that it has with one order, so give it no ability of the game's that has the same.
