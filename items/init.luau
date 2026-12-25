-- Items: what those of a type do for the unit that has them.
local Units = require "@units"

local PICK, DROP = EVENT_PLAYER_UNIT_PICKUP_ITEM, EVENT_PLAYER_UNIT_DROP_ITEM

local Items = {}

type Has = { unit: unit, item: item, over: boolean }
local codes: {[number]: Event<Has>} = {} -- for each type that has code of its own
local held: {Has} = {} -- those that living units have
local left = event("left") :: (has: Has) -> Happening<boolean> -- a unit has an item no more

local function has(u: unit, i: item): ()
  if IsUnitIllusion(u) then return end -- an image has the looks alone
  for _, h in ipairs { table.unpack(held) } do
    if h.item == i and h.unit == u then return end
    if h.item == i then happen(left, true, h) end
  end
  detach("an item", function()
    local me = { unit = u, item = i, over = false }
    table.insert(held, me)
    atEnd(function()
      me.over = true
      for at, h in ipairs(held) do if h == me then table.remove(held, at) end end
    end)
    Units.fell(u):ends()
    left(me):ends()
    local code = codes[GetItemTypeId(i)]
    if code then happen(code, me) end
    wait(math.huge)
  end)
end

event("an item", { PICK, DROP }, function()
  return { unit = GetTriggerUnit(), item = GetManipulatedItem(), has = GetTriggerEventId() == PICK }
end)():on(function(m)
  local u, i = m.unit, m.item
  if m.has then return has(u, i) end
  -- what a hero puts on, or back into his bag, he drops and picks up again in the same moment
  if UnitExtendedInventorySize(u) > 0 then
    wait(0)
    if UnitHasItem(u, i) or UnitHasItemBagged(u, i) or UnitHasItemEquipped(u, i) then return end
  end
  for _, h in ipairs { table.unpack(held) } do
    if h.item == i and h.unit == u then happen(left, true, h) end
  end
end)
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
  if id == what and not finished and GetObjectName(code) == "Default string" then
    error(`the open map has no item type {id}`, 2)
  end
  local function life(h: Has): ()
    if h.over then return end -- another's code has used it up or taken it away
    Units.fell(h.unit):ends()
    left(h):ends()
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
