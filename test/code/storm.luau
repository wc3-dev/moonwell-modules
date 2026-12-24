-- Blade Storm: an image walks near a place, spins to it and cuts whoever stands by. Two storms of
-- one hero that touch become one.
local Places, Units, Moves = require "@places", require "@units", require "@moves"
local distance, effect, place = Places.distance, Places.effect, Places.of
local died, paused = Units.died, Units.paused
local more = require "more"

local WHIRL = "Abilities\\Spells\\Orc\\Whirlwind\\WhirlwindTarget.mdl"
local SPINS, PULSE, PULL = 3, 0.25, 0.3 -- seconds

type Storm = {
  image: unit, hero: unit, merges: number, born: number, ends: number,
  into: Storm?, coming: number,
}
local storms: {Storm} = {}

local function radius(s: Storm): number return 200 * (1 + 0.1 * s.merges) end

-- The one with more merges goes on, or the older. One that others come to does not go itself.
local function meet(a: Storm): ()
  for _, b in storms do
    local touch = distance(a.image, b.image) < radius(a) + radius(b)
    if a ~= b and a.hero == b.hero and not b.into and touch then
      local stays, goes = a, b
      local older = b.merges == a.merges and b.born < a.born
      if older or b.merges > a.merges then stays, goes = b, a end
      if goes.coming == 0 then
        goes.into = stays
        stays.coming += 1
        return
      end
    end
  end
end

local function spin(me: Storm, goal: Places.Point): ()
  give(me.image, paused, true)
  give(me.image, more.spin, true)
  me.ends = now() + SPINS
  each(function() return { me.merges } end, 0.02):run("look", function(merges)
    multiply(me.image, Units.size, 1 + 0.1 * merges)
    effect(WHIRL, me.image)
  end)
  run("cut", function()
    while true do
      wait(PULSE)
      for _, foe in more.foes(me.hero, radius(me), me.image) do
        more.strike(me.hero, foe, 40 * PULSE * (1 + 0.1 * me.merges))
      end
    end
  end)
  race(function()
    Moves.glide(me.image, goal, distance(me.image, goal) / 700)
    waitUntil(function() return now() >= me.ends end, 0.02)
  end, function()
    local other = waitUntil(function() return me.into end, 0.02)
    local from, part = place(me.image), 0
    while part < 1 do
      wait(0.02)
      if not Units.alive(other.image) then return end -- it has no place any more
      part = math.min(1, part + 0.02 / PULL)
      local to = place(other.image)
      SetUnitX(me.image, from.x + (to.x - from.x) * part * part)
      SetUnitY(me.image, from.y + (to.y - from.y) * part * part)
    end
    other.merges += me.merges + 1
    other.ends = math.max(other.ends, me.ends)
  end)
end

return function(hero: unit, image: unit, goal: Places.Point): ()
  local me: Storm = { image = image, hero = hero, merges = 0, born = now(), ends = 0, coming = 0 }
  more.keep(storms, me)
  atEnd(function()
    if me.into then me.into.coming -= 1 end
    Units.remove(image)
  end)
  died(image):ends()
  run("meet", function()
    while not me.into do
      meet(me)
      wait(0.02)
    end
  end)
  while distance(image, goal) > 400 and not me.into do
    IssuePointOrder(image, "move", goal.x, goal.y)
    wait(0.1)
  end
  spin(me, goal)
end
