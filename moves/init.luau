-- Moves: ways for a unit to go somewhere that the game does not have.
local Places, Units = require "@places", require "@units"

local Moves = {}

-- Whether the map goes on there. A unit that is put into the black around it can't walk out again,
-- and one that is put farther out ends the game when it walks.
local function open(x: number, y: number): boolean
  return not IsTerrainPathable(x, y, PATHING_TYPE_FLYABILITY) -- which tells if it is closed
end

-- As much of a step as leads to where it is open: all of it, or what is left to the edge.
local function part(step: number, free: (number) -> boolean): number
  if free(step) then return step end
  local far = 0
  for i = 1, 12 do if free(far + step / 2 ^ i) then far += step / 2 ^ i end end
  return far
end

---Moves a unit in a line, or in an arc of that height, and waits until it is there, at the edge of
---the map or dead. Two moves at once add up.
function Moves.glide(u: unit, to: Places.Where, seconds: number, arc: number?): ()
  race(function() -- a script of its own, so that the height it gives goes with it
    Units.fell(u):ends()
    local steps, goal = math.max(1, math.floor(seconds / 0.02 + 0.5)), Places.of(to)
    local dx, dy = (goal.x - GetUnitX(u)) / steps, (goal.y - GetUnitY(u)) / steps
    local lift = give(u, Units.height, 0)
    for i = 1, steps do
      wait(0.02)
      if not Units.alive(u) then wait(math.huge) end -- until it is told that he fell
      local x, y = GetUnitX(u), GetUnitY(u)
      local out = not open(x, y) and open(goal.x, goal.y) -- one that is there may come in
      x += part(dx, function(by) return out or open(x + by, y) end)
      y += part(dy, function(by) return out or open(x, y + by) end)
      SetUnitX(u, x)
      SetUnitY(u, y)
      lift(4 * i / steps * (1 - i / steps) * (arc or 0))
    end
  end)
end

return Moves
