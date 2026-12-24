-- Combat: what happens to a unit that is hurt, and what scripts make of it.

export type Wound = { target: unit, source: unit?, attack: boolean, amount: number }
export type Hit = {
  target: unit, source: unit?, attack: boolean, amount: number, plus: number, times: number,
}
type OfUnit<T> = (unit: unit?, by: unit?) -> Happening<T>

local Combat = {}

-- A hit has three moments, so that what scripts do to it gives the same result in any order.
-- The game tells the last two with one event, so that `hurt` always comes after `wound`.

---A unit is about to be hurt, before armor: add to `plus` and multiply `times`.
Combat.hit = event("hit") :: OfUnit<Hit>
---Armor has taken its part: a shield takes from `amount`.
Combat.wound = event("wound") :: OfUnit<Wound>
---The unit loses this much life, which it still has in this moment. The game's hits of 0, such as
---when a spell is cast at it, don't count.
Combat.hurt = event("hurt") :: OfUnit<Wound>

local function tells(kind: playerunitevent, first: any, last: any): ()
  local game = event("a hit", kind, function() return true end)
  game():on(function()
    local was = GetEventDamage()
    local h: Hit = {
      target = BlzGetEventDamageTarget(), source = GetEventDamageSource(),
      attack = BlzGetEventIsAttack(), amount = was, plus = 0, times = 1,
    }
    happen(first, h, h.target, h.source)
    if was <= 0 then return end -- one that hurts nobody stays so
    local is = math.max(0, (h.amount + h.plus) * h.times)
    if is ~= was then BlzSetEventDamage(is) end
    if last and is > 0 then happen(last, h, h.target, h.source) end
  end)
end
tells(EVENT_PLAYER_UNIT_DAMAGING, Combat.hit)
tells(EVENT_PLAYER_UNIT_DAMAGED, Combat.wound, Combat.hurt)

return Combat
