-- Moves: ways for a unit to go somewhere that the game does not have.
local Places, Units = require "@places", require "@units"

local Moves = {}

-- Whether the map goes on there. A unit that is put into the black around it can't walk out again,
-- and one that is put farther out ends the game when it walks.
local function open(x: number, y: number): boolean
  return not IsTerrainPathable(x, y, PATHING_TYPE_FLYABILITY) -- which tells if it is closed
end

---Moves a unit in a line, or in an arc of that height, and waits until it is there, at the edge of
---the map or dead. Two moves at once add up.
function Moves.glide(u: unit, to: Places.Where, seconds: number, arc: number?): ()
  race(function() -- a script of its own, so that the height it gives goes with it
    Units.died(u):ends()
    local steps, goal = math.max(1, math.floor(seconds / 0.02 + 0.5)), Places.of(to)
    local dx, dy = (goal.x - GetUnitX(u)) / steps, (goal.y - GetUnitY(u)) / steps
    local lift = give(u, Units.height, 0)
    for i = 1, steps do
      wait(0.02)
      local x, y = GetUnitX(u), GetUnitY(u)
      local out = not open(x, y) -- one that is there already may come in
      if out or open(x + dx, y) then x += dx end
      if out or open(x, y + dy) then y += dy end
      SetUnitX(u, x)
      SetUnitY(u, y)
      lift(4 * i / steps * (1 - i / steps) * (arc or 0))
    end
  end)
end

return Moves
