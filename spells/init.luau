-- Spells: abilities that do what the map's own code says, each time that a unit casts one.
local Places, Units = require "@places", require "@units"

type Ranked = number | {number} -- one for all ranks, or one for each
export type Cast = { caster: unit, target: unit, point: Places.Point, rank: number }
export type Data = {
  id: string, name: string, target: "none" | "point" | "unit", cast: (Cast) -> (),
  icon: string?, hotkey: string?, button: {number}?, tip: (string | {string})?,
  ranks: number?, range: Ranked?, area: Ranked?, mana: Ranked?, cooldown: Ranked?,
  fields: AbilityFields?, -- any other field of the ability, by its name in the World Editor
  [string]: never,
}
---What `spell` gives: the data, and the code and the order that the open map has for it.
export type Spell = {
  id: string, name: string, target: string, code: number, order: string, cast: (Cast) -> (),
  icon: any, hotkey: any, button: any, tip: any, ranks: any, range: any, area: any, mana: any,
  cooldown: any, fields: any,
}

local Spells = {}

-- A spell is a copy of Channel, which does nothing by itself, with an order of its own. A unit with
-- two of one order casts the wrong one, and when they have different targets, the game soon refuses
-- that order to all units. So when every order is taken, spells with the same target share theirs.
-- These are the orders that spells can have: those that the game uses least come first.
local ORDERS = [[
ambush autodispel batteringram battleroar challengingcall cleansingfire clusterrockets
consecration corrosivebreath creepdevour creepthunderbolt creepthunderclap darkconversion
darksummoning elementalfury fanofknives forkedlightning freezingbreath grabtree headsplitter
heroicchallenge heroicslash incineratearrow inspirecourage lightningshield magicleash mindrot
neutralspell replenish righteousfury scout selfdestruct soulpreservation spiritofvengeance
summonfactory sweepingstrike transmute undeadvengeance unstableconcoction valiantcharge volcano
warcry wateryminion witheringfire acidbomb animatedead antimagicshell attributemodskill avatar
banish berserk blackarrow blink blizzard bloodlust breathoffire cannibalize carrionscarabs
carrionswarm chainlightning charm chemicalrage cloudoffog controlmagic cripple curse cyclone
darkritual deathanddecay deathcoil deathpact detonate devour dispel doom drunkenhaze earthquake
eattree ensnare entangle entanglingroots evileye faeriefire farsight flamestrike flare
forceofnature frenzy frostarmor frostnova heal healingspray healingward healingwave hex holybolt
howlofterror impale inferno innerfire invisibility locustswarm manaburn massteleport
metamorphosis mirrorimage monsoon parasite phaseshift poisonarrowstarg polymorph possession
purge rainoffire raisedead rejuvination renew replenishlife replenishmana restoration
resurrection roar sacrifice sentinel shadowstrike shockwave silence sleep slow soulburn
spellshield spellsteal spiritlink spiritwolf stampede starfall stasistrap stomp summongrizzly
summonphoenix summonquillbeast summonwareagle taunt thunderbolt thunderclap tornado tranquility
unholyfrenzy unholyfrenzyaoe unsummon vengeance voodoo ward waterelemental web whirlwind
windwalk
]]
local TARGETS = { none = 0, unit = 1, point = 2 } -- as the game counts them
local free, taken = {} :: {string}, { none = {}, unit = {}, point = {} } :: {[string]: {string}}
for name in ORDERS:gmatch("%a+") do free[#free + 1] = name end

local function order(target: string): string
  local name = table.remove(free, 1) or table.remove(taken[target], 1) :: string
  table.insert(taken[target], name)
  return name
end

-- The ability behind a spell. A list that is shorter than its ranks goes on with its last entry.
local function ability(s: any): any
  local d: any = {
    id = s.id, from = "ANcl", name = s.name, levels = s.ranks or 1, heroAbility = false,
    targetType = TARGETS[s.target], baseOrderID_Ncl6 = order(s.target),
    options = if s.target == "point" and s.area then 3 else 1, -- 2 is its circle on the ground
    followThroughTime = 0, artDuration = 0, disableOtherAbilities = false,
    caster = "", target = "", effect = "", -- else it shows the game's Death Pact
    tooltipNormal = s.name, tooltipNormalExtended = s.tip or " ", hotkeyNormal = s.hotkey,
    castRange = s.range or 700, areaOfEffect = s.area or 0, manaCost = s.mana or 0,
    cooldown = s.cooldown or 0,
  }
  if s.icon then -- a path, or the name alone of one of the game's
    local path = s.icon:find("[\\/.]")
    d.iconNormal = if path then s.icon else `ReplaceableTextures\\CommandButtons\\{s.icon}.blp`
  end
  if s.button then d.buttonPositionNormalX, d.buttonPositionNormalY = s.button[1], s.button[2] end
  for name, value in s.fields or {} do d[name] = value end
  for name, value in d do
    if type(value) ~= "table" then continue end
    d[name] = {}
    for rank = 1, d.levels do d[name][rank] = value[math.min(rank, #value)] end
  end
  return d
end

---- spells while a map is worked on: the open map has them as they were when it was opened ----

-- It has blank abilities too, for each kind of target: a spell that is newer than it takes one.
local BLANKS, BLANK_RANKS = 4, 5
local blanks: {[string]: {string}} = { none = {}, unit = {}, point = {} }
for target, ids in blanks do
  for i = 1, BLANKS do
    local id = `M{target:sub(1, 1)}0{i}`
    local d = ability { id = id, name = "blank", target = target, ranks = BLANK_RANKS }
    if finished then continue end -- the orders are the same as before
    object.ability(d, {})
    ids[i] = id
  end
end

-- What the open map has for a spell: its own ability if that fits, or a blank.
local function find(d: any, target: string): any
  local function fits(here: any): boolean
    return here ~= nil and here.from == d.from and here.targetType == d.targetType
      and here.levels >= d.levels
  end
  local here, ids = object.open(d.id), blanks[target]
  while not fits(here) and #ids > 0 do here = object.open(table.remove(ids, 1) :: string) end
  return if fits(here) then here else nil
end

-- What `fit` gives a unit's spell. A change in anything else needs the map opened again.
local FITS = " iconNormal buttonPositionNormalX buttonPositionNormalY tooltipNormal "
  .. "tooltipNormalExtended castRange areaOfEffect cooldown manaCost "

-- Gives a unit's spell the numbers and texts that the code has now.
local function fit(u: unit, code: number, d: any): ()
  local a = BlzGetUnitAbility(u, code)
  if d.iconNormal then BlzSetAbilityIcon(code, d.iconNormal) end
  if d.buttonPositionNormalX then BlzSetAbilityPosX(code, d.buttonPositionNormalX) end
  if d.buttonPositionNormalY then BlzSetAbilityPosY(code, d.buttonPositionNormalY) end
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

---- what maps use ----

local byId: {[string]: Spell}, byCode: {[number]: Spell} = {}, {}
local data: {[string]: any} = {} -- the ability of each, by its id

---A spell of the map's own: `cast` plays each time that a unit casts it.
function Spells.spell(values: Data): Spell
  local s, d, fixed = values :: any, ability(values), {} :: {string}
  if s.hotkey then fixed[1] = "hotkeyNormal" end
  for name in s.fields or {} do
    if not FITS:find(` {name} `) then fixed[#fixed + 1] = name end
  end
  object.ability(d, fixed)
  local here = find(d, s.target)
  s.code, s.order = if here then FourCC(here.id) else 0, if here then here.baseOrderID_Ncl6 else ""
  byId[s.id], byCode[s.code], data[s.id] = s, s, d
  return s
end

local known: {[number]: Stat<unit, boolean>} = {}
local function has(code: number): Stat<unit, boolean>
  known[code] = known[code] or {
    name = "ability " .. code, base = false,
    read = function(u) return GetUnitAbilityLevel(u, code) > 0 end,
    write = function(u, yes) -- one that is not permanent goes when the unit turns into another type
      if yes then UnitAddAbility(u, code) else UnitRemoveAbility(u, code) end
      UnitMakeAbilityPermanent(u, yes, code)
    end,
  }
  return known[code]
end

---Gives a unit a spell, or any ability by its type or code, for as long as the script lasts.
function Spells.teach(unit: unit, what: string | AbilityType | Spell, rank: number?): ()
  local id = if type(what) == "table" then (what :: any).id else what :: string
  local s = byId[id]
  local code = if s then s.code else FourCC(id)
  if code == 0 then error(`the open map has no ability left for {s.name}: open it again`, 2) end
  give(unit, has(code), true)
  if GetUnitAbilityLevel(unit, code) == 0 then error(`the map has no ability {id}`, 2) end
  if s then
    for _, other in byId do
      local both = other ~= s and other.order == s.order
      if both and GetUnitAbilityLevel(unit, other.code) > 0 then
        error(`{s.name} and {other.name} have one order, {s.order}, so no unit can have both`, 2)
      end
    end
    if not finished then fit(unit, code, data[id]) end
  end
  if rank then SetUnitAbilityLevel(unit, code, rank) end
end

---Orders a unit to cast a spell that it has. Gives false if the game refuses the order.
function Spells.cast(unit: unit, spell: Spell, where: Places.Where?): boolean
  if spell.target == "none" then return IssueImmediateOrder(unit, spell.order) end
  if spell.target == "unit" then return IssueTargetOrder(unit, spell.order, where :: widget) end
  local p = Places.of(where :: Places.Where)
  return IssuePointOrder(unit, spell.order, p.x, p.y)
end

local NONE = { __index = function(_, name) error(`this cast has no {name}`, 2) end }
local casts = event("cast", EVENT_PLAYER_UNIT_SPELL_EFFECT, function()
  return byCode[GetSpellAbilityId()]
end)
casts():on(function(s)
  local caster = GetTriggerUnit()
  -- of a spell without one the game gives the caster, or an older target
  local target = if s.target == "unit" then GetSpellTargetUnit() else nil
  local point = Places.of(target or caster)
  if s.target == "point" then point = Places.at(GetSpellTargetX(), GetSpellTargetY()) end
  local rank = GetUnitAbilityLevel(caster, s.code)
  local cast = { caster = caster, target = target, point = point, rank = rank }
  detach(s.name, function()
    Units.died(caster):ends()
    s.cast(setmetatable(cast, NONE) :: any)
  end)
end)

return Spells
