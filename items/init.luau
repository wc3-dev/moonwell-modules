-- Items: what those of a type do for the unit that has them.
local Units = require "@units"

local PICK, DROP = EVENT_PLAYER_UNIT_PICKUP_ITEM, EVENT_PLAYER_UNIT_DROP_ITEM

local Items = {}

type Has = { unit: unit, item: item, over: boolean }
local codes: {[number]: Event<Has>} = {} -- for each type that has code of its own
local held: {Has} = {} -- those that living units have

-- An item goes to a unit, or to none.
local moved = event("an item", { PICK, DROP }, function()
  local i, to = GetManipulatedItem(), nil :: unit?
  if GetTriggerEventId() == PICK then to = GetTriggerUnit() end
  return { unit = to, item = i }, i
end)

local function has(u: unit, i: item): ()
  if IsUnitIllusion(u) then return end -- an image has the looks alone
  for _, h in ipairs(held) do if h.item == i and h.unit == u then return end end
  detach("an item", function()
    local me = { unit = u, item = i, over = false }
    table.insert(held, me)
    atEnd(function()
      me.over = true
      for at, h in ipairs(held) do if h == me then table.remove(held, at) end end
    end)
    Units.died(u):ends()
    moved(i):ends()
    local code = codes[GetItemTypeId(i)]
    if code then happen(code, me) end
    wait(math.huge)
  end)
end

moved():on(function(m) if m.unit then has(m.unit, m.item) end end)
Units.came():on(function(u) -- with what it has already: a hero comes back with his items
  local function see(i: item?): () if i then has(u, i) end end
  for slot = 0, UnitInventorySize(u) - 1 do see(UnitItemInSlot(u, slot)) end
  local bag = UnitExtendedInventorySize(u) -- without one a unit wears nothing either
  for slot = 0, bag - 1 do see(UnitItemInBagSlot(u, slot)) end
  for slot = 0, if bag > 0 then 8 else -1 do
    see(UnitItemInEquipmentSlot(u, ConvertLoadoutSlot(slot)))
  end
end)

---Plays code for each item of a type and the living unit that has it, for as long as it has it.
function Items.carried(what: string | ItemType, body: (unit, item) -> ()): ()
  local id, name = what :: string, what :: string
  if type(what) == "table" then id, name = what.id, what.name or what.id end
  local code = FourCC(id)
  local function life(h: Has): ()
    if h.over then return end -- another's code has used it up or taken it away
    Units.died(h.unit):ends()
    moved(h.item):ends()
    body(h.unit, h.item)
    wait(math.huge) -- what it gave stays until then
  end
  codes[code] = codes[code] or event(name)
  codes[code]():on(life)
  for _, h in ipairs { table.unpack(held) } do
    if GetItemTypeId(h.item) == code then run(name, function() life(h) end) end
  end
end

return Items
