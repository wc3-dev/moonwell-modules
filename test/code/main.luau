-- A busy battle: two armies, two captains with all the spells here, the Warden, and scripts that
-- meddle with everyone. `mw twin` plays it as two players, who must see the same battle.
local Places, Units = require "@places", require "@units"
local Spells, Moves = require "@spells", require "@moves"
local at, place = Places.at, Places.of
local armor, attackSpeed = Units.armor, Units.attackSpeed
local damage, died, hidden = Units.damage, Units.died, Units.hidden
local invulnerable, near = Units.invulnerable, Units.near
local paused, spawn, speed = Units.paused, Units.spawn, Units.speed
local teach = Spells.teach
local flurry, more, skyfall = require "flurry", require "more", require "skyfall"
local storm, warden = require "storm", require "warden"
local LIGHT = "Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl"
local A, B = Player(0), Player(1)

local function R(low: number, high: number): number return GetRandomReal(low, high) end

FogEnable(false)
FogMaskEnable(false)
SetPlayerAlliance(A, B, ALLIANCE_PASSIVE, false)
SetPlayerAlliance(B, A, ALLIANCE_PASSIVE, false)
warden.helpersEvery, warden.fireEvery, warden.fireLasts = 5, 3, 2

local function soldiers(what: string, owner: player, x: number, toward: number): ()
  while true do
    for i = 1, 5 do
      detach("soldier", function()
        local u = spawn(what, owner, at(x, i * 90 - 270 + R(-20, 20)))
        IssuePointOrder(u, "attack", toward, R(-300, 300))
        died(u):ends()
        wait(24)
      end)
    end
    wait(R(3, 5))
  end
end

local function wanderer(i: number): ()
  local what, owner = "hpea", A
  if i % 2 == 0 then what, owner = "opeo", B end
  local u = spawn(what, owner, at(R(-900, 900), R(700, 1100)))
  give(u, invulnerable, true)
  while true do
    local to = at(R(-900, 900), R(700, 1100))
    race(function() Moves.glide(u, to, R(0.3, 1.5), if i % 3 == 0 then 120 else nil) end,
      function() wait(R(0.2, 2)) end)
    if GetRandomInt(1, 4) == 1 then more.flash(LIGHT, u) end
    wait(R(0.02, 0.3))
  end
end

local function captain(what: string, owner: player, x: number): ()
  while true do
    race(function() -- of one: goes on when he has fallen
      local hero = spawn(what, owner, at(x, R(-200, 200)))
      BlzSetUnitMaxHP(hero, 3000)
      SetWidgetLife(hero, 3000)
      teach(hero, skyfall)
      run("flurry", function() flurry(hero, function() end) end)
      each(function() return more.friends(hero, 500) end):run("aura", function(who)
        give(who, armor, 3)
        multiply(who, speed, 1.1)
      end)
      run("fights", function()
        while true do
          IssuePointOrder(hero, "attack", R(-200, 200), R(-200, 200))
          wait(R(1, 2.5))
          SetUnitState(hero, UNIT_STATE_MANA, 200)
          BlzEndUnitAbilityCooldown(hero, skyfall.code or 0)
          local foes = more.foes(hero, 600)
          if #foes > 0 then
            local aim = place(foes[GetRandomInt(1, #foes)])
            IssuePointOrder(hero, skyfall.order, aim.x, aim.y)
          end
          wait(0.8)
        end
      end)
      died(hero):wait()
    end)
    wait(1)
  end
end

local function meddler(i: number): ()
  local numbers = { armor, damage, speed, attackSpeed, Units.size, Units.height }
  while true do
    wait(R(0.2, 1))
    local all = near(at(R(-900, 900), R(-300, 300)), 300)
    local who = all[GetRandomInt(1, math.max(1, #all))]
    if who then
      detach("meddles", function()
        died(who):ends()
        local kind = GetRandomInt(1, 8)
        if kind > 6 then
          give(who, if kind == 7 then paused else hidden, true)
        elseif GetRandomInt(0, 1) == 0 then
          give(who, numbers[kind], GetRandomInt(1, 9))
        else
          multiply(who, numbers[kind], R(0.7, 1.4))
        end
        if i % 3 == 0 then
          more.shield(who, 40)
        elseif i % 3 == 1 then
          more.crit(who, 2)
        else
          more.thorns(who, 5)
        end
        wait(R(0.5, 3))
      end)
    end
  end
end

run("humans", function() soldiers("hfoo", A, -900, 900) end)
run("orcs", function() soldiers("ogru", B, 900, -900) end)
run("one", function() captain("Hpal", A, -500) end)
run("two", function() captain("Obla", B, 500) end)
for i = 1, 30 do run("wanderer", function() wanderer(i) end) end
for i = 1, 6 do run("meddler", function() meddler(i) end) end

local mage = spawn("Hamg", A, at(-900, -700))
give(mage, invulnerable, true)
run("storms", function()
  while true do
    wait(R(3, 5))
    for i = 1, 3 do
      detach("storm", function()
        storm(mage, spawn("hfoo", A, at(-700, i * 200 - 400), 0), at(R(-100, 300), R(-200, 200)))
      end)
    end
  end
end)

run("the warden", function()
  while true do
    run("comes", function()
      local boss = spawn(warden.type, B, at(400, -100))
      IssuePointOrder(boss, "attack", -400, 0)
      race(function() died(boss):wait() end, function()
        wait(20)
        KillUnit(boss)
      end)
    end)
    wait(22)
  end
end)

run("gold", function()
  while true do
    wait(R(0.1, 1))
    for _, p in { A, B } do
      local gold = GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD)
      SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, gold + GetRandomInt(1, 50))
    end
  end
end)

-- what each computer shows is its own
for i, p in { A, B } do
  run("sees", function()
    while true do
      only(p, function()
        local sees = `player {i}, camera {GetCameraTargetPositionX()}, clock {os.clock()}`
        ClearTextMessages()
        DisplayTimedTextToPlayer(p, 0, 0, 1, sees)
      end)
      wait(0.1)
    end
  end)
end

-- what one computer alone knows decides where a rifleman stands, for everyone
local rifle = spawn("hrif", A, at(-900, -900))
while true do
  local clock = tonumber(ask(A, function() return ("%.4f"):format(os.clock()) end) or "") or 0
  SetUnitX(rifle, -900 + clock * 100 % 100)
  SetUnitY(rifle, -900 + clock * 10000 % 100)
  wait(0.4)
end
