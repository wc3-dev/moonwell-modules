-- Phantom Step, a dash along a line that cuts each foe on the way once, and a missile that follows
-- its target.
local Places, Units = require "@places", require "@units"
local at, distance, effect, place = Places.at, Places.distance, Places.effect, Places.of
local alive, paused = Units.alive, Units.paused
local more = require "more"
local step = {}

-- how far along the dash the animation is, every 20 ms
local TRAVEL = {
  0.008, 0.037, 0.093, 0.180, 0.299, 0.449, 0.619, 0.770, 0.874, 0.933, 0.971, 0.989, 1,
}

function step.dash(u: unit, to: Places.Point, radius: number, harm: number): ()
  give(u, paused, true)
  SetUnitAnimation(u, "attack slam")
  wait(0.16)
  local from, cut = place(u), {} :: {[unit]: boolean}
  for _, part in TRAVEL do
    wait(0.02)
    local was = place(u)
    SetUnitX(u, from.x + (to.x - from.x) * part)
    SetUnitY(u, from.y + (to.y - from.y) * part)
    -- half the way more than the radius, so that the fastest moments skip nobody
    local here = place(u)
    local middle = at((was.x + here.x) / 2, (was.y + here.y) / 2)
    for _, foe in more.foes(u, radius + distance(was, here) / 2, middle) do
      if not cut[foe] then
        cut[foe] = true
        more.strike(u, foe, harm)
      end
    end
  end
end

---Flies to a unit, or on to where it was last seen, and gives the place when it is there.
function step.missile(
  model: string, from: Places.Point, high: number, target: unit, fast: number
): Places.Point
  local here, aim, flown = from, place(target), 0
  local missile = effect(model, from)
  while true do
    wait(0.02)
    if alive(target) then aim = place(target) end
    local left = distance(here, aim)
    if left <= fast * 0.02 then return aim end
    local part = fast * 0.02 / left
    here = at(here.x + (aim.x - here.x) * part, here.y + (aim.y - here.y) * part)
    flown += fast * 0.02
    local dips = high + (60 - high) * math.min(1, flown / (flown + left))
    BlzSetSpecialEffectPosition(missile, here.x, here.y, dips)
    BlzSetSpecialEffectYaw(missile, math.atan(aim.y - here.y, aim.x - here.x))
  end
end

return step
