-- What the moves module promises.
local Moves, Places, Units = require "@moves", require "@places", require "@units"

scene("glide: in a line, in an arc, and two at once", function()
  local a, b = Units.spawn("hfoo", Player(0), Places.at(0, 0)),
    Units.spawn("hfoo", Player(0), Places.at(0, 300))
  local from, highest = now(), 0
  run("looks", function()
    while true do
      highest = math.max(highest, GetUnitFlyHeight(a))
      wait(0.02)
    end
  end)
  Moves.glide(a, Places.at(400, 0), 0.5, 120)
  check("it takes so long", math.abs(now() - from - 0.5) < 0.03, now() - from)
  check("he is there", Places.distance(a, Places.at(400, 0)) < 5, Places.of(a))
  check("he was in the air", math.abs(highest - 120) < 5, highest)
  check("and is down again", GetUnitFlyHeight(a) < 1, GetUnitFlyHeight(a))
  run("one", function() Moves.glide(b, Places.at(300, 300), 0.5) end)
  run("the other", function() Moves.glide(b, Places.at(0, 600), 0.5) end)
  wait(0.6)
  check("two add up", Places.distance(b, Places.at(300, 600)) < 5, Places.of(b))
end)

scene("a glide that is cut short leaves nothing behind", function()
  local u = Units.spawn("hfoo", Player(0), Places.at(0, 0))
  local s = run("leaps", function() Moves.glide(u, Places.at(600, 0), 1, 200) end)
  wait(0.5)
  check("he is on his way", GetUnitFlyHeight(u) > 150, GetUnitFlyHeight(u))
  stop(s)
  check("he is on the ground", GetUnitFlyHeight(u) < 1, GetUnitFlyHeight(u))
end)
