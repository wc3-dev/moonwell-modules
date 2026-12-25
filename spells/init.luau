-- Spells: abilities that do what the map's own code says, each time that a unit casts one.
local Places, Units = require "@places", require "@units"

type Ranked = number | {number} -- one for all ranks, or one for each
---The target is a unit, or an item or a tree for a spell whose `targetsAllowed` says so.
export type Cast = { caster: unit, target: any, point: Places.Point, rank: number }
export type Data = {
  id: string, name: string, target: "none" | "point" | "unit", cast: (Cast) -> (),
  icon: string?, hotkey: string?, button: {number}?, tip: (string | {string})?,
  ranks: number?, range: Ranked?, area: Ranked?, mana: Ranked?, cooldown: Ranked?,
  fields: AbilityFields?, [string]: never, -- any other field, by its name in the World Editor
}
---What `spell` gives: the data, and the code and the order that the open map has for it.
export type Spell = {
  id: string, name: string, target: string, code: number, order: string, cast: (Cast) -> (),
  icon: any, hotkey: any, button: any, tip: any, ranks: any, range: any, area: any, mana: any,
  cooldown: any, fields: any,
}

local Spells = {}

-- A spell is a copy of Channel, which does nothing by itself, with an order of its own. A unit with
-- two of one order casts the wrong one. And the first ability in a game that has an order, the
-- game's own too, settles whether that goes at a point: those that differ can then be refused, as
-- the game's Blizzard was after a spell on a unit. So a spell gets an order that the game aims the
-- same way, from these, which begin with those that it uses least.
local orders: {[string]: string} = {
  none = [[ambush battleroar cleansingfire consecration corrosivebreath creepthunderclap
    elementalfury fanofknives freezingbreath headsplitter heroicchallenge inspirecourage replenish
    scout spiritofvengeance undeadvengeance warcry wateryminion animatedead attributemodskill avatar
    berserk cannibalize chemicalrage frenzy howlofterror locustswarm metamorphosis mirrorimage
    phaseshift replenishlife replenishmana resurrection roar spellshield spiritwolf starfall stomp
    summongrizzly summonphoenix summonquillbeast summonwareagle taunt thunderclap tranquility
    unholyfrenzyaoe voodoo waterelemental whirlwind windwalk]],
  unit = [[autodispel creepdevour creepthunderbolt darkconversion forkedlightning grabtree
    heroicslash incineratearrow lightningshield magicleash mindrot soulpreservation transmute
    unstableconcoction acidbomb antimagicshell banish blackarrow bloodlust carrionscarabs
    chainlightning charm controlmagic cripple curse cyclone darkritual deathcoil deathpact devour
    doom drunkenhaze eattree ensnare entangle entanglingroots faeriefire frostarmor frostnova heal
    healingwave hex holybolt innerfire invisibility manaburn parasite poisonarrowstarg polymorph
    possession purge raisedead rejuvination renew restoration sacrifice sentinel shadowstrike sleep
    slow soulburn spellsteal spiritlink thunderbolt unholyfrenzy unsummon vengeance web]],
  point = [[batteringram clusterrockets darksummoning neutralspell righteousfury selfdestruct
    summonfactory sweepingstrike valiantcharge volcano witheringfire blink blizzard breathoffire
    carrionswarm cloudoffog deathanddecay detonate dispel earthquake evileye farsight flamestrike
    flare forceofnature healingspray healingward impale inferno massteleport monsoon rainoffire
    shockwave silence stampede stasistrap tornado ward]],
}

local function order(target: string): string
  local name, others = orders[target]:match("(%a+)%s+(.*)")
  orders[target] = `{others} {name}` -- when all are taken, spells with the same target share them
  return name :: string
end

-- The ability behind a spell. A list that is shorter than its ranks goes on with its last entry.
local function ability(s: any): any
  local icon, place = s.icon or "BTNDeathPact", s.button or { 2, 0 } -- else those of Channel
  if not icon:find("[\\/.]") then icon = `ReplaceableTextures\\CommandButtons\\{icon}.blp` end
  if place[1] > 3 or place[2] > 2 then error(s.name .. ": the last button is at { 3, 2 }", 3) end
  local d: any = {
    id = s.id, from = "ANcl", name = s.name, levels = s.ranks or 1, heroAbility = false,
    targetType = ({ none = 0, unit = 1, point = 2 })[s.target], -- as the game counts them
    baseOrderID_Ncl6 = order(s.target), cooldown = s.cooldown or 0,
    options = if s.target == "point" and s.area then 3 else 1, -- 2 is its circle on the ground
    followThroughTime = 0, artDuration = 0, disableOtherAbilities = false,
    caster = "", target = "", effect = "", -- else it shows the game's Death Pact
    iconNormal = icon, buttonPositionNormalX = place[1], buttonPositionNormalY = place[2],
    tooltipNormal = s.name, tooltipNormalExtended = s.tip or " ", hotkeyNormal = s.hotkey or "",
    castRange = s.range or 700, areaOfEffect = s.area or 0, manaCost = s.mana or 0,
  }
  for name, value in s.fields or {} do d[name] = value end
  for name, value in d do
    if type(value) ~= "table" then continue end
    if #value == 0 then error(`{s.name}: its {name} is an empty list`, 3) end
    d[name] = {}
    for rank = 1, d.levels do d[name][rank] = value[math.min(rank, #value)] end
  end
  return d
end

---- spells while a map is worked on: the open map has them as they were when it was opened ----

-- It has blank abilities too, for each kind of target: a spell that is newer than it takes one.
local blanks: {[string]: {string}} = { none = {}, unit = {}, point = {} }
for target, ids in blanks do
  for i = 1, 4 do
    ids[i] = `M{target:sub(1, 1)}0{i}`
    local d = ability { id = ids[i], name = "blank", target = target, ranks = 5 }
    if not finished then object.ability(d, {}) end -- the orders are the same as before
  end
end

-- All spells, and the ability of each by its code.
local byId: {[string]: Spell}, byCode: {[number]: Spell}, data: {[number]: any} = {}, {}, {}

-- What the open map has for a spell: its own ability if that fits, or a blank that no spell has.
local function find(d: any, target: string): any
  for _, id in ipairs { d.id, table.unpack(blanks[target]) } do
    local here = object.open(id) :: any
    local fits = here and here.from == d.from and here.targetType == d.targetType
    if fits and here.levels >= d.levels and not byCode[FourCC(id)] then return here end
  end
  return nil
end

-- What `fit` gives a unit's spell. A change in anything else needs the map opened again.
local FITS = " iconNormal buttonPositionNormalX buttonPositionNormalY tooltipNormal "
  .. "tooltipNormalExtended castRange areaOfEffect cooldown manaCost "

-- Gives a unit's spell the numbers and texts that the code has now.
local function fit(u: unit, code: number): ()
  local a, d = BlzGetUnitAbility(u, code), data[code]
  if finished or not a or not d then return end
  BlzSetAbilityIcon(code, d.iconNormal)
  BlzSetAbilityPosX(code, d.buttonPositionNormalX)
  BlzSetAbilityPosY(code, d.buttonPositionNormalY)
  for i = 0, d.levels - 1 do
    local function of(name: string): any
      return if type(d[name]) == "table" then d[name][i + 1] else d[name]
    end
    BlzSetAbilityTooltip(code, of "tooltipNormal", i)
    BlzSetAbilityExtendedTooltip(code, of "tooltipNormalExtended", i)
    BlzSetAbilityRealLevelField(a, ABILITY_RLF_CAST_RANGE, i, of "castRange")
    BlzSetAbilityRealLevelField(a, ABILITY_RLF_AREA_OF_EFFECT, i, of "areaOfEffect")
    BlzSetUnitAbilityCooldown(u, code, i, of "cooldown")
    BlzSetUnitAbilityManaCost(u, code, i, of "manaCost")
  end
end

-- So those get them too that have a spell by their type, by a skill point or from an item.
local has = event("has", { EVENT_PLAYER_HERO_SKILL, EVENT_PLAYER_UNIT_PICKUP_ITEM }, GetTriggerUnit)
for _, comes in if finished then {} else { Units.came(), has() } do
  comes:on(function(u) for code in data do fit(u, code) end end)
end

---- what maps use ----

---A spell of the map's own: `cast` plays each time that a unit casts it.
function Spells.spell(values: Data): Spell
  local s, d, fixed = values :: any, ability(values), {} :: {string}
  if s.hotkey then fixed[1] = "hotkeyNormal" end
  if d.options ~= 1 then fixed[#fixed + 1] = "options" end
  for name in s.fields or {} do if not FITS:find(` {name} `) then fixed[#fixed + 1] = name end end
  object.ability(d, fixed)
  local here = find(d, s.target)
  s.code, s.order = if here then FourCC(here.id) else 0, if here then here.baseOrderID_Ncl6 else ""
  byId[s.id], byCode[s.code], data[s.code] = s, s, d
  return s
end

-- The highest rank of a unit's spell counts: its own, or one that so many scripts have `given`.
-- What raises it from what it `was`, such as a skill point, is `more` for all of them. Its own is
-- kept for each type that the unit has been: one may have the ability by itself, and another not.
type Rank = { own: {[number]: number}, more: number, was: number, given: {[number]: number} }
local looks: {[number]: Stat<unit, number>}, ranks: {[number]: {[unit]: Rank}} = {}, {}

-- Sets the rank, and says whether a script still gives one.
local function settle(u: unit, code: number): boolean
  local r, given, lent = ranks[code][u], -math.huge, {} :: {item}
  if not r then return false end
  -- An item's comes before the unit's own for all functions of the game, so it is put aside.
  local cools, slots = BlzGetUnitAbilityCooldownRemaining(u, code), UnitInventorySize(u)
  for slot = 0, slots + 8 do -- the last nine are what it wears
    local i = if slot < slots then UnitItemInSlot(u, slot)
      else UnitItemInEquipmentSlot(u, ConvertLoadoutSlot(slot - slots))
    if i and BlzItemRemoveAbility(i, code) then lent[#lent + 1] = i end
  end
  -- the game stops at the last rank, but the open map's ability can have more than the code says
  local most = if data[code] then data[code].levels else math.huge
  local is, level = GetUnitTypeId(u), math.min(GetUnitAbilityLevel(u, code), most)
  if level > 0 then r.more += level - r.was else r.own[is] = -r.more end -- it has lost its own
  for rank, scripts in r.given do if scripts > 0 then given = math.max(given, rank) end end
  local rank = math.min(math.max(0, (r.own[is] or 0) + r.more, given + r.more), most)
  -- One that is not permanent goes when the unit turns into another type. That is well for one that
  -- it had by itself, and lost so: as its old type it has its own again.
  if rank > 0 and UnitAddAbility(u, code) then UnitMakeAbilityPermanent(u, r.own[is] == 0, code) end
  if rank == 0 then UnitRemoveAbility(u, code) end
  SetUnitAbilityLevel(u, code, rank)
  fit(u, code)
  r.was = GetUnitAbilityLevel(u, code)
  for _, i in ipairs(lent) do BlzItemAddAbility(i, code) end
  if #lent > 0 then BlzStartUnitAbilityCooldown(u, code, cools) end
  if #lent > 0 and given + r.more > 0 then SetUnitAbilityLevel(u, code, rank) end
  return given > -math.huge
end

---Gives a unit a spell, or any ability by its type or code, for as long as the script lasts.
function Spells.teach(unit: unit, what: string | AbilityType | Spell, rank: number?): ()
  local id = if type(what) == "table" then (what :: any).id else what :: string
  local s = byId[id]
  local code = if s then s.code else FourCC(id)
  if code == 0 then error(`the open map has no ability left for {s.name}: open it again`, 2) end
  for _, other in if s then byId else {} do
    if other ~= s and other.order == s.order and GetUnitAbilityLevel(unit, other.code) > 0 then
      error(`{s.name} and {other.name} have one order, {s.order}, so no unit can have both`, 2)
    end
  end
  ranks[code] = ranks[code] or {}
  looks[code] = looks[code] or { -- the core looks whether the game has changed it
    name = "ability " .. code, base = 0,
    read = function(u) return GetUnitAbilityLevel(u, code) end,
    write = function(u) settle(u, code) end,
  }
  local r: Rank = ranks[code][unit] or { own = {}, more = 0, was = 0, given = {} }
  ranks[code][unit] = r
  settle(unit, code) -- what it has by now is its own
  local mine = (rank or 1) - r.more
  r.given[mine] = (r.given[mine] or 0) + 1
  give(unit, looks[code], 0)
  atEnd(function()
    r.given[mine] -= 1
    if not settle(unit, code) then ranks[code][unit] = nil end
  end)
  if ranks[code][unit] ~= r or GetUnitTypeId(unit) == 0 then return end -- it can have none any more
  settle(unit, code)
  if GetUnitAbilityLevel(unit, code) == 0 then error(`the map has no ability {id}`, 2) end
end

---Orders a unit to cast a spell that it has. Gives false if the game refuses the order.
function Spells.cast(unit: unit, spell: Spell, where: Places.Where?): boolean
  if spell.target == "none" then return IssueImmediateOrder(unit, spell.order) end
  if not where then error(`{spell.name} is cast on a {spell.target}: say on which`, 2) end
  if spell.target == "unit" then return IssueTargetOrder(unit, spell.order, where :: widget) end
  local p = Places.of(where)
  return IssuePointOrder(unit, spell.order, p.x, p.y)
end

local NONE = { __index = function(_, name) error(`this cast has no {name}`, 2) end }
event("cast", EVENT_PLAYER_UNIT_SPELL_EFFECT, function()
  local s, caster, target = byCode[GetSpellAbilityId()], GetTriggerUnit(), nil :: any
  if not s then return nil end
  local thing = GetSpellTargetItem() or GetSpellTargetDestructable()
  -- of another spell the game gives the caster, or an older target
  if s.target == "unit" then target = GetSpellTargetUnit() or thing end
  local point = Places.of(target or caster) -- the game's is where the target was before
  if s.target == "point" then point = Places.at(GetSpellTargetX(), GetSpellTargetY()) end
  local rank = GetUnitAbilityLevel(caster, s.code)
  -- A cast at an item or a tree goes on for the caster's whole move, and until then the game
  -- swallows an order to cast the same. But a stop takes the orders with it that wait behind.
  local waits = BlzGetUnitOrderCount(caster) > 1
  if target and target == thing and not waits then IssueImmediateOrder(caster, "stop") end
  return { spell = s, caster = caster, target = target, point = point, rank = rank }
end)():on(function(c)
  detach(c.spell.name, function()
    Units.fell(c.caster):ends()
    c.spell.cast(setmetatable(c, NONE) :: any)
  end)
end)

return Spells
