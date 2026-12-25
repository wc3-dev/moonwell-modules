-- What the places module promises.
local Places, Units = require "@places", require "@units"
local at, distance, effect, place = Places.at, Places.distance, Places.effect, Places.of
local near, spawn = Units.near, Units.spawn

local function close(a: number, b: number, by: number?): boolean
  return math.abs(a - b) <= (by or 0.5)
end

scene("points: at, place and distance", function()
  local u = spawn("hfoo", Player(0), at(300, 400), 90)
  local p = place(u)
  check("place of a unit", close(p.x, 300) and close(p.y, 400), `{p.x}, {p.y}`)
  check("place of a point is the point", place(p) == p)
  check("how far", close(distance(u, at(0, 0)), 500) and distance(p, p) == 0, distance(u, at(0, 0)))
  check("facing", close(GetUnitFacing(u), 90, 2), GetUnitFacing(u))
  local ring = own(CreateItem(FourCC("ratc"), -600, 0), RemoveItem)
  check("an item is a place too", close(distance(ring, at(-600, 300)), 300, 40), place(ring))
end)

scene("a region is a place, and near finds who is in it or by it", function()
  local camp = own(Rect(-400, -100, 400, 100), RemoveRect)
  local middle = place(camp)
  check("its middle", middle.x == 0 and middle.y == 0, middle)
  local x, y, wide, high = Places.box(camp)
  check("and its size", x == 0 and y == 0 and wide == 400 and high == 100, `{wide}, {high}`)
  local inner, outer = distance(at(390, 90), camp), distance(camp, at(700, 500))
  check("nothing from what is in it", inner == 0, inner)
  check("the way to its edge", close(outer, 500), outer)
  local a, b = spawn("hfoo", Player(0), at(350, 50)), spawn("hfoo", Player(0), at(0, 220))
  local inside, by = near(camp, 0), near(camp, 150)
  check("one is in it", #inside == 1 and inside[1] == a, #inside)
  check("two are by it", #by == 2, #by)
  local log: {string} = {}
  each(function() return near(camp, 0) end):run("in the camp", function(u)
    table.insert(log, if u == a then "a comes" else "b comes")
    atEnd(function() table.insert(log, if u == a then "a goes" else "b goes") end)
    wait(math.huge)
  end)
  SetUnitPosition(a, 900, 0)
  wait(0.15)
  SetUnitPosition(b, 0, 0)
  wait(0.15)
  local all = table.concat(log, ", ")
  check("who comes and who goes", all == "a comes, a goes, b comes", all)
  local u = spawn("hpea", Player(0), camp)
  check("spawn puts one in its middle", distance(u, at(0, 0)) < 100, place(u))
end)

scene("effect: at a point and on a unit", function()
  local model = "Abilities\\Spells\\Human\\DevotionAura\\DevotionAura.mdl"
  local e: effect, on: effect = nil :: any, nil :: any
  local u = spawn("hfoo", Player(0), at(0, 0))
  local s = run("a while", function()
    e = effect(model, at(200, 100))
    on = effect(model, u, "overhead")
    local x = ask(Player(0), function() return tostring(BlzGetLocalSpecialEffectX(e)) end)
    check("it is there", x ~= nil and close(tonumber(x) or 0, 200), x)
  end)
  waitUntil(function() return s.over end) -- the answer of a busy computer takes a while
end)
