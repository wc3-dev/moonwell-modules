-- Places: points and regions, how far apart things are, and models that are shown somewhere.

export type Point = { x: number, y: number }
---Where something is or goes: a point, a unit or item, or a region of the World Editor's.
export type Where = Point | widget | rect

local Places = {}

-- What the game calls a kind of thing: a unit, an item, a destructable, or a rect for a region.
local function kind(where: Where): string
  return if type(where) == "table" then "point" else tostring(where):match("^%a+") or ""
end

-- Each kind's type. The game gives 0 for a thing that is gone, and the middle of the map for where.
local TYPES: {[string]: (any) -> number} = {
  unit = GetUnitTypeId, item = GetItemTypeId, destructable = GetDestructableTypeId,
}

---The middle of a place, and half its width and height, which only a region has.
function Places.box(where: Where): (number, number, number, number)
  if type(where) == "table" then return where.x, where.y, 0, 0 end
  local w, is = where :: any, kind(where)
  if TYPES[is] and TYPES[is](w) == 0 then error(`the {is} is gone, and so is its place`, 3) end
  if is ~= "rect" then return GetWidgetX(w), GetWidgetY(w), 0, 0 end
  local x, y = GetRectCenterX(w), GetRectCenterY(w)
  return x, y, GetRectMaxX(w) - x, GetRectMaxY(w) - y
end

---A point.
function Places.at(x: number, y: number): Point return { x = x, y = y } end

---The point where something is, or the middle of a region. Of a point it gives the point itself.
function Places.of(where: Where): Point
  if type(where) == "table" then return where end
  local x, y = Places.box(where)
  return { x = x, y = y }
end

---How far apart two are. A region is as far as its nearest edge, and not away from what is in it.
function Places.distance(a: Where, b: Where): number
  local ax, ay, aw, ah = Places.box(a)
  local bx, by, bw, bh = Places.box(b)
  local x, y = math.abs(ax - bx) - aw - bw, math.abs(ay - by) - ah - bh
  return math.sqrt(math.max(0, x) ^ 2 + math.max(0, y) ^ 2)
end

---The point at a distance and in a direction: 0 is to the right, 90 up.
function Places.around(where: Where, far: number, degrees: number): Point
  local x, y = Places.box(where)
  local angle = math.rad(degrees)
  return { x = x + far * math.cos(angle), y = y + far * math.sin(angle) }
end

---Shows a model at a place, or on a unit or item, for as long as the running script lasts.
function Places.effect(model: string, where: Where, attach: string?): effect
  if type(where) ~= "table" and kind(where) ~= "rect" then
    return own(AddSpecialEffectTarget(model, where :: any, attach or "origin"), DestroyEffect)
  end
  local p = Places.of(where)
  return own(AddSpecialEffect(model, p.x, p.y), DestroyEffect)
end

return Places
