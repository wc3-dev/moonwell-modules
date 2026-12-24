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
-- two of one order casts the wrong one. And the first ability in a game that has an order, the
-- game's own too, settles whether that goes at a point: those that differ can then be refused, as
-- the game's Blizzard was after a spell on a unit. So a spell gets an order that the game aims the
-- same way, from these, which begin with those that it uses least.
local orders: {[string]: string} = {
  none = [[ambush battleroar challengingcall cleansingfire consecration corrosivebreath
    creepthunderclap elementalfury fanofknives freezingbreath headsplitter heroicchallenge
    inspirecourage replenish scout spiritofvengeance undeadvengeance warcry wateryminion
    animatedead attributemodskill avatar berserk cannibalize chemicalrage frenzy howlofterror
    locustswarm metamorphosis mirrorimage phaseshift replenishlife replenishmana resurrection roar
    spellshield spiritwolf starfall stomp summongrizzly summonphoenix summonquillbeast
    summonwareagle taunt thunderclap tranquility unholyfrenzyaoe voodoo waterelemental whirlwind
    windwalk]],
  unit = [[autodispel creepdevour creepthunderbolt darkconversion forkedlightning grabtree
    heroicslash incineratearrow lightningshield magicleash mindrot soulpreservation transmute
    unstableconcoction acidbomb antimagicshell banish blackarrow bloodlust carrionscarabs
    chainlightning charm controlmagic cripple curse cyclone darkritual deathcoil deathpact devour
    doom drunkenhaze eattree ensnare entangle entanglingroots faeriefire frostarmor frostnova heal
    healingwave hex holybolt innerfire invisibility manaburn parasite poisonarrowstarg polymorph
    possession purge raisedead rejuvination renew restoration sacrifice sentinel shadowstrike
    sleep slow soulburn spellsteal spiritlink thunderbolt unholyfrenzy unsummon vengeance web]],
  point = [[batteringram clusterrockets darksummoning neutralspell righteousfury selfdestruct
    summonfactory sweepingstrike valiantcharge volcano witheringfire blink blizzard breathoffire
    carrionswarm cloudoffog deathanddecay detonate dispel earthquake evileye farsight flamestrike
    flare forceofnature healingspray healingward impale inferno massteleport monsoon rainoffire
    shockwave silence stampede stasistrap tornado ward]],
}
local TARGETS = { none = 0, unit = 1, point = 2 } -- as the game counts them

local function order(target: string): string
  local name, others = orders[target]:match("(%a+)%s+(.*)")
  orders[target] = `{others} {name}` -- when all are taken, spells with the same target share them
  return name :: string
end

-- The ability behind a spell. A list that is shorter than its ranks goes on with its last entry.
local function ability(s: any): any
  local icon, place = s.icon or "BTNDeathPact", s.button or { 2, 0 } -- else those of Channel
  if not icon:find("[\\/.]") then icon = `ReplaceableTextures\\CommandButtons\\{icon}.blp` end
  local d: any = {
    id = s.id, from = "ANcl", name = s.name, levels = s.ranks or 1, heroAbility = false,
    targetType = TARGETS[s.target], baseOrderID_Ncl6 = order(s.target),
    options = if s.target == "point" and s.area then 3 else 1, -- 2 is its circle on the ground
    followThroughTime = 0, artDuration = 0, disableOtherAbilities = false,
    caster = "", target = "", effect = "", -- else it shows the game's Death Pact
    iconNormal = icon, buttonPositionNormalX = place[1], buttonPositionNormalY = place[2],
    tooltipNormal = s.name, tooltipNormalExtended = s.tip or " ", hotkeyNormal = s.hotkey or "",
    castRange = s.range or 700, areaOfEffect = s.area or 0, manaCost = s.mana or 0,
    cooldown = s.cooldown or 0,
  }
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

local byId: {[string]: Spell}, byCode: {[number]: Spell} = {}, {}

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
local function fit(u: unit, code: number, d: any): ()
  local a = BlzGetUnitAbility(u, code)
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

---- what maps use ----

local data: {[number]: any} = {} -- the ability of each, by its code

---A spell of the map's own: `cast` plays each time that a unit casts it.
function Spells.spell(values: Data): Spell
  local s, d, fixed = values :: any, ability(values), {} :: {string}
  if s.hotkey then fixed[1] = "hotkeyNormal" end
  if d.options ~= 1 then fixed[#fixed + 1] = "options" end
  for name in s.fields or {} do
    if not FITS:find(` {name} `) then fixed[#fixed + 1] = name end
  end
  object.ability(d, fixed)
  local here = find(d, s.target)
  s.code, s.order = if here then FourCC(here.id) else 0, if here then here.baseOrderID_Ncl6 else ""
  byId[s.id], byCode[s.code], data[s.code] = s, s, d
  return s
end

-- The highest rank that a script gives a unit's spell counts, or the unit's own if that is higher:
-- what it learns meanwhile stays.
type Rank = { own: number, was: number, given: {number} }
local known: {[number]: Stat<unit, boolean>}, ranks: {[number]: {[unit]: Rank}} = {}, {}

local function settle(u: unit, code: number): ()
  local r, level = ranks[code][u], GetUnitAbilityLevel(u, code)
  if not r or level == 0 then return end
  if not finished and data[code] then fit(u, code, data[code]) end
  r.own = math.max(1, r.own + level - r.was)
  SetUnitAbilityLevel(u, code, math.max(r.own, table.unpack(r.given)))
  r.was = GetUnitAbilityLevel(u, code)
end

local function has(code: number): Stat<unit, boolean>
  ranks[code] = ranks[code] or {}
  known[code] = known[code] or {
    name = "ability " .. code, base = false,
    read = function(u) return GetUnitAbilityLevel(u, code) > 0 end,
    write = function(u, yes) -- one that is not permanent goes when the unit turns into another type
      if yes then UnitAddAbility(u, code) else UnitRemoveAbility(u, code) end
      UnitMakeAbilityPermanent(u, yes, code)
      local r = if yes then ranks[code][u] else nil
      if r then r.own, r.was = 1, 1 settle(u, code) end -- it was an item's, which is gone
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
  for _, other in if s then byId else {} do
    local both = other ~= s and other.order == s.order
    if both and GetUnitAbilityLevel(unit, other.code) > 0 then
      error(`{s.name} and {other.name} have one order, {s.order}, so no unit can have both`, 2)
    end
  end
  give(unit, has(code), true)
  local level, mine, over = GetUnitAbilityLevel(unit, code), rank or 1, false
  local r = ranks[code][unit] or { own = level, was = level, given = {} }
  ranks[code][unit] = r
  table.insert(r.given, mine)
  atEnd(function()
    over = true
    for i, given in ipairs(r.given) do
      if given == mine then table.remove(r.given, i) break end
    end
    settle(unit, code)
    if #r.given == 0 then ranks[code][unit] = nil end
  end)
  if over or GetUnitTypeId(unit) == 0 then return end -- it can have none any more
  if level == 0 then error(`the map has no ability {id}`, 2) end
  settle(unit, code)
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
local casts = event("cast", EVENT_PLAYER_UNIT_SPELL_EFFECT, function()
  return byCode[GetSpellAbilityId()]
end)
casts():on(function(s)
  local caster, target = GetTriggerUnit(), nil :: any
  if s.target == "unit" then -- of another the game gives the caster, or an older target
    target = GetSpellTargetUnit() or GetSpellTargetItem() or GetSpellTargetDestructable()
  end
  local point = Places.of(caster)
  if s.target ~= "none" then point = Places.at(GetSpellTargetX(), GetSpellTargetY()) end
  local rank = GetUnitAbilityLevel(caster, s.code)
  local cast = { caster = caster, target = target, point = point, rank = rank }
  -- at an item or a tree the game goes on casting, and then swallows the next order to cast it
  if target and target ~= GetSpellTargetUnit() then IssueImmediateOrder(caster, "stop") end
  detach(s.name, function()
    Units.died(caster):ends()
    s.cast(setmetatable(cast, NONE) :: any)
  end)
end)

return Spells
