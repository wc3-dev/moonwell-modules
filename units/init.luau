-- Units: making and finding them, what those of a type do, and the numbers that they have.
local Places = require "@places"

type Where = Places.Where
export type Death = { unit: unit, killer: unit? }
type OfUnit<T> = (unit: unit?, by: unit?) -> Happening<T>

local Units = {}

-- All units in the order in which they came, and the type that each lives as. That is 0 for one
-- that has died or was not looked at yet, and -1 for one that an Ankh or Reincarnation will bring
-- back: it has fallen, but the game tells no death.
local all: {unit}, as: {[unit]: number} = {}, {}
local function know(u: unit): () if not as[u] then all[#all + 1], as[u] = u, 0 end end

-- Those that were removed. The game still has them until its next moment.
local removed: {[unit]: boolean} = {}

---Whether a unit lives. False for one that has been removed.
function Units.alive(unit: unit): boolean
  if removed[unit] or GetUnitTypeId(unit) == 0 then return false end
  return not IsUnitType(unit, UNIT_TYPE_DEAD) -- a corpse can have life
end
local alive = Units.alive

---A unit dies. Whoever asks for a certain one hears it too when that is removed.
Units.died = event("died", nil, nil, function(unit): Death?
  know(unit) -- else nobody sees that it is gone, if that is before it is looked at
  local dead = GetUnitTypeId(unit) == 0 or not alive(unit) and as[unit] == 0
  return if dead then { unit = unit, killer = nil } else nil
end) :: OfUnit<Death>

---A unit falls: it dies, or lies there until an Ankh or Reincarnation brings it back. The code of
---its type and its items ends with this. So a death is told first, and its event is made first, for
---the core tells of a removed unit in that order: that code hears of it too.
Units.fell = event("fell", nil, nil, function(unit): unit?
  know(unit)
  return if alive(unit) then nil else unit
end) :: (unit: unit?) -> Happening<unit>

event("a death", EVENT_PLAYER_UNIT_DEATH, function()
  local death: Death = { unit = GetTriggerUnit(), killer = GetKillingUnit() }
  if as[death.unit] then as[death.unit] = 0 end
  if not removed[death.unit] then return death end
  RemoveUnit(death.unit) -- else a blow in the moment that it was removed leaves its body
  return nil -- who waited for its death has heard it
end)():on(function(d)
  happen(Units.died, d, d.unit, d.killer)
  happen(Units.fell, d.unit, d.unit)
end)

---A unit comes to life: it is new, has come back, or has turned into another type.
Units.came = event("came") :: (unit: unit?) -> Happening<unit>

---- the units of the map ----

local turned = event("turned") :: (unit: unit) -> Happening<boolean>
local codes: {[number]: Event<unit>} = {} -- for each type that has code of its own
local group = own(CreateGroup(), DestroyGroup)

-- Buildings that are being built or upgraded, which are not yet what they will be. With the data of
-- The Frozen Throne the game gives the new type from the start of an upgrade on.
local rising: {[unit]: boolean} = {}
local function risen(name: string, yes: boolean, kinds: {playerunitevent}): ()
  event(name, kinds, GetTriggerUnit)():on(function(u) rising[u] = yes end)
end
risen("rises", true, { EVENT_PLAYER_UNIT_CONSTRUCT_START, EVENT_PLAYER_UNIT_UPGRADE_START })
risen("stands", false, { EVENT_PLAYER_UNIT_CONSTRUCT_FINISH, EVENT_PLAYER_UNIT_UPGRADE_CANCEL,
  EVENT_PLAYER_UNIT_UPGRADE_FINISH })

local function look(u: unit): ()
  know(u)
  local was, is = as[u], GetUnitTypeId(u)
  if not alive(u) then is = if was == 0 then 0 else -1 end
  if is == was or rising[u] then return end
  as[u] = is
  if is == -1 then happen(Units.fell, u, u) return end
  -- One that turns or comes back has lost some of what scripts give it: a pause, being hidden.
  run("again", function() refresh(u) end)
  if was > 0 then happen(turned, true, u) end
  if codes[is] then happen(codes[is], u) end
  if alive(u) then happen(Units.came, u, u) end -- its code may have taken it away
end

local function everyone(): {unit} -- also those that `near` leaves out: the hidden and the dead
  local list = {} :: {unit}
  for i = 0, 27 do
    GroupEnumUnitsOfPlayer(group, Player(i), nil)
    for at = 0, BlzGroupGetSize(group) - 1 do list[#list + 1] = BlzGroupUnitAt(group, at) end
  end
  return list
end

detach("units", function()
  local everywhere = own(GetWorldBounds(), RemoveRect)
  for _, u in ipairs(Units.near(everywhere, 0)) do look(u) end -- the World Editor's
  -- The game doesn't tell when a unit turns into another type or when each dead one comes back.
  -- Of new ones it tells only through a region of the whole map, whose cells cost each save up to
  -- 0.4 seconds on a large one. So all are looked at again and again.
  while true do
    wait(0.1) -- those that a save has removed are still a player's in the same moment
    local list = everyone()
    for _, u in ipairs(list) do look(u) end
    if #all > #list then -- some are gone
      for i = #all, 1, -1 do
        local u = all[i]
        if GetUnitTypeId(u) ~= 0 then continue end
        table.remove(all, i)
        as[u], rising[u], removed[u] = nil, nil, nil
        run("gone", function() refresh(u) end) -- else who waits for its death waits for ever
      end
    end
  end
end)

---Plays code for each unit of a type, whoever made it, for as long as the unit lives.
function Units.lives(what: string | UnitType, body: (unit) -> ()): ()
  local id, name = what :: string, what :: string
  if type(what) == "table" then id, name = what.id, what.name or what.id end
  local code = FourCC(id)
  if id == what and not finished and GetObjectName(code) == "Default string" then
    error(`the open map has no unit type {id}`, 2)
  end
  local function life(u: unit): ()
    -- an image has the looks alone, and another's code may have taken the unit away
    if IsUnitIllusion(u) or not alive(u) then return end
    Units.fell(u):ends()
    turned(u):ends()
    body(u)
    wait(math.huge) -- what it gave stays until then
  end
  codes[code] = codes[code] or event(name)
  codes[code]():on(life)
  for _, u in ipairs { table.unpack(all) } do
    if as[u] == code then run(name, function() life(u) end) end
  end
end

---Makes a unit that is there for as long as the running script lasts.
function Units.spawn(what: string | UnitType, owner: player, where: Where, facing: number?): unit
  local id, p = if type(what) == "table" then what.id else what :: string, Places.of(where)
  local u = CreateUnit(owner, FourCC(id), p.x, p.y, facing or 270)
  own(u or error(`the open map has no unit type {id}`, 2), Units.remove)
  look(u) -- its type's code begins now
  return u
end

---Removes a unit, and what waits for its death goes on.
function Units.remove(unit: unit): ()
  know(unit)
  removed[unit], as[unit] = true, 0
  refresh(unit)
  RemoveUnit(unit)
end

---The living units within a radius, or only those that `which` holds for. In a region: radius 0.
function Units.near(where: Where, radius: number, which: ((unit) -> boolean)?): {unit}
  local there, found = {} :: {unit}, {} :: {unit}
  local x, y, wide, high = Places.box(where)
  GroupEnumUnitsInRange(group, x, y, radius + math.sqrt(wide ^ 2 + high ^ 2), nil)
  for i = 0, BlzGroupGetSize(group) - 1 do there[i + 1] = BlzGroupUnitAt(group, i) end
  for _, u in ipairs(there) do
    local inside = wide + high == 0 or Places.distance(u, where) <= radius
    if inside and alive(u) and (not which or which(u)) then found[#found + 1] = u end
  end
  return found
end

---- the numbers of units, for `give`, `multiply` and `get` ----

---Armor, with what the game itself adds.
Units.armor = {
  name = "armor", base = 0, read = BlzGetUnitArmor, write = BlzSetUnitArmor,
} :: Stat<unit, number>

-- Damage and the pace of attacks sit in abilities, as those of the game's items do. No unit and no
-- item of the game's has these two. One that is not permanent goes when the unit turns into another
-- type.
local function bonus(u: unit, id: string, by: number, set: (ability) -> ...any): ()
  local code = FourCC(id)
  if by ~= 0 then UnitAddAbility(u, code) else UnitRemoveAbility(u, code) end
  UnitMakeAbilityPermanent(u, by ~= 0, code)
  if by ~= 0 then set(BlzGetUnitAbility(u, code)) end
end

-- That of a unit's first attack, or of its second where only that is on, as for an Ancient
-- Protector in the ground.
local function blow(u: unit): number
  local is, on = BlzGetUnitWeaponBooleanField, UNIT_WEAPON_BF_ATTACKS_ENABLED
  return BlzGetUnitBaseDamage(u, if is(u, on, 1) and not is(u, on, 0) then 1 else 0)
end

---What a unit's attacks deal, without the dice. What scripts add shows as that of an item.
Units.damage = {
  name = "damage", base = 0, read = blow,
  write = function(u, value: number)
    local by = math.floor(value - blow(u) + 0.5)
    bonus(u, "ADN5", by, function(a)
      BlzSetAbilityIntegerLevelField(a, ABILITY_ILF_ATTACK_BONUS, 0, by)
    end)
  end,
} :: Stat<unit, number>

---How fast a unit walks.
Units.speed = {
  name = "speed", base = 0, read = GetUnitDefaultMoveSpeed, write = SetUnitMoveSpeed,
} :: Stat<unit, number>

---How fast a unit attacks: 1 is its usual pace, and 1.5 half as fast again.
---Agility and items add to it, and the game keeps it between 0.2 and 5.
Units.attackSpeed = {
  name = "attack speed", base = 1,
  write = function(u, value: number)
    bonus(u, "AASw", value - 1, function(a)
      BlzSetAbilityRealLevelField(a, ABILITY_RLF_ATTACK_SPEED_INCREASE_ISX1, 0, value - 1)
    end)
  end,
} :: Stat<unit, number>

---A paused unit does nothing.
Units.paused = { name = "paused", base = false, write = BlzPauseUnitEx } :: Stat<unit, boolean>

---An invulnerable unit can't be hurt or aimed at.
Units.invulnerable = {
  name = "invulnerable", base = false, read = BlzIsUnitInvulnerable, write = SetUnitInvulnerable,
} :: Stat<unit, boolean>

---A hidden unit is not seen, and nothing finds it.
Units.hidden = {
  name = "hidden", base = false, read = IsUnitHidden,
  write = function(u, yes) ShowUnit(u, not yes) end,
} :: Stat<unit, boolean>

---How large a unit is drawn: 1 is its usual size.
Units.size = {
  name = "size", base = 1,
  write = function(u, value: number) -- a type's own scale differs between the graphics
    local scale = value * BlzGetUnitRealField(u, UNIT_RF_SCALING_VALUE)
    SetUnitScale(u, scale, scale, scale)
  end,
} :: Stat<unit, number>

---How much higher above the ground a unit is than usual.
Units.height = {
  name = "height", base = 0,
  write = function(u, value: number)
    local crow = FourCC("Amrf") -- lets a unit that walks leave the ground
    if UnitAddAbility(u, crow) then UnitRemoveAbility(u, crow) end
    SetUnitFlyHeight(u, GetUnitDefaultFlyHeight(u) + value, 0)
  end,
} :: Stat<unit, number>

return Units
