-- Moves: ways for a unit to go somewhere that the game does not have.
local Places, Units = require "@places", require "@units"

local Moves = {}

---Moves a unit in a line, or in an arc of that height, and waits until it is there.
---Two moves at once add up.
function Moves.glide(u: unit, to: Places.Where, seconds: number, arc: number?): ()
  race(function() -- a script of its own, so that the height it gives goes with it
    local steps, goal = math.max(1, math.floor(seconds / 0.02 + 0.5)), Places.of(to)
    local dx, dy = (goal.x - GetUnitX(u)) / steps, (goal.y - GetUnitY(u)) / steps
    local lift = give(u, Units.height, 0)
    for i = 1, steps do
      wait(0.02)
      SetUnitX(u, GetUnitX(u) + dx)
      SetUnitY(u, GetUnitY(u) + dy)
      lift(4 * i / steps * (1 - i / steps) * (arc or 0))
    end
  end)
end

return Moves
