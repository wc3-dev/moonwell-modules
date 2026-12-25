# Combat

What happens to a unit that is hurt, and what scripts make of it. It needs no other module.

| Name | It happens when |
|---|---|
| `Combat.hit(unit?, by?)` | a unit is about to be hurt |
| `Combat.wound(unit?, by?)` | armor has taken its part of `amount` |
| `Combat.hurt(unit?, by?)` | the unit loses `amount` life |

Each gives a table with `target`, `source`, `attack` and `amount`, and `hit` one with `plus` and
`times` too. In `hurt` the unit still has that life, and it can be less than `amount`. The game also
tells of hits of 0, such as when a spell is cast at a unit. Those are a `hit` and a `wound`, but
nobody is hurt, whatever is added.

A hit is changed in its moments: in `hit` add to `plus` and multiply `times`, in `wound` only take
from `amount`. So a critical strike, a shield and a drain of life do the same whichever came first:

```lua
local Combat = require "@combat"

Combat.hit(nil, hero):on(function(h) h.times *= 2 end)
Combat.wound(hero):on(function(w) w.amount = math.max(0, w.amount - 30) end)
Combat.hurt(nil, hero):on(function(w)
  SetWidgetLife(hero, GetWidgetLife(hero) + w.amount * 0.2)
end)
```

`attack` is true for an attack and false for what a spell or your code does. Your code hurts with
the game's `UnitDamageTarget`. The game's table counts there: `ATTACK_TYPE_MAGIC` does double to a
footman and half to a hero. `ATTACK_TYPE_CHAOS` with `DAMAGE_TYPE_UNIVERSAL` takes just the life
that you say, though none from a unit that is banished.
