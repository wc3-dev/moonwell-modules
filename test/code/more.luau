-- What spells and scenes here share.
local Places, Units = require "@places", require "@units"
local Combat, Moves = require "@combat", require "@moves"
local at, place = Places.at, Places.of
local near = Units.near
local hit, hurt, wound = Combat.hit, Combat.hurt, Combat.wound
local more = {}

---Hurts a unit with an attack's magic.
function more.strike(by: unit, target: unit, amount: number): ()
  UnitDamageTarget(by, target, amount, true, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, nil)
end

function more.foes(of: unit, radius: number, where: Places.Where?): {unit}
  return near(where or of, radius, function(u) return IsUnitEnemy(u, GetOwningPlayer(of)) end)
end

function more.friends(of: unit, radius: number, where: Places.Where?): {unit}
  return near(where or of, radius, function(u) return IsUnitAlly(u, GetOwningPlayer(of)) end)
end

---Plays an effect once.
function more.flash(model: string, where: Places.Where): ()
  DestroyEffect(AddSpecialEffect(model, place(where).x, place(where).y))
end

---Holds an entry in a list for as long as the running script lasts.
function more.keep<T>(list: {T}, entry: T): ()
  list[#list + 1] = entry
  atEnd(function()
    for i, e in list do
      if e == entry then
        table.remove(list, i)
        return
      end
    end
  end)
end

---Waits for the next basic attack of a unit that lands.
function more.landed(by: unit): Combat.Hit
  local h: Combat.Hit
  repeat h = hit(nil, by):wait() until h.attack
  return h
end

-- events that no module has

more.swing = event("swing", EVENT_PLAYER_UNIT_ATTACKED, function()
  return GetAttacker(), GetTriggerUnit(), GetAttacker()
end)

more.ordered = event("ordered", {
  EVENT_PLAYER_UNIT_ISSUED_ORDER, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER,
}, function() return GetIssuedOrderId(), GetTriggerUnit() end)

-- numbers that no module has

more.lifesteal = { name = "lifesteal", base = 0 } :: Stat<unit, number>
local function posture(name: string): Stat<unit, boolean>
  return {
    name = name, base = false,
    write = function(u, yes) AddUnitAnimationProperties(u, name, yes) end,
  }
end
more.spin = posture("spin")
more.alternate = posture("alternate")

-- four features that meet in one hit and know nothing of each other
more.everyHit = false -- scenes strike with UnitDamageTarget, which is no attack to the game

function more.crit(u: unit, times: number): ()
  hit(nil, u):on(function(h) if h.attack or more.everyHit then h.times *= times end end)
end

---Gives a function that tells how much the shield still holds.
function more.shield(u: unit, holds: number): () -> number
  wound(u):on(function(w)
    local took = math.min(holds, w.amount)
    holds -= took
    w.amount -= took
  end)
  return function() return holds end
end

function more.leech(u: unit): ()
  hurt(nil, u):on(function(w)
    SetWidgetLife(u, GetWidgetLife(u) + w.amount * get(u, more.lifesteal))
  end)
end

function more.thorns(u: unit, back: number): ()
  hurt(u):on(function(w)
    if (w.attack or more.everyHit) and w.source then more.strike(u, w.source, back) end
  end)
end

return more
