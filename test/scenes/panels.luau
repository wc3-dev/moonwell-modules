-- What the panels module promises, tried with small panels.
local Panels, Places, Units = require "@panels", require "@places", require "@units"
local at = Places.at
local alive, hidden, spawn = Units.alive, Units.hidden, Units.spawn
local show = Panels.show
local BACK = "UI\\Widgets\\ToolTips\\Human\\human-tooltip-background.blp"
local me, other = Player(0), Player(1)

-- What a frame is like can only be asked for.
local function seen(f: framehandle): boolean
  return ask(me, function() return tostring(BlzFrameIsVisible(f)) end) == "true"
end
local function isOn(f: framehandle): boolean
  return ask(me, function() return tostring(BlzFrameGetEnable(f)) end) == "true"
end

scene("a panel follows the game, for the one who sees it", function()
  local hero = spawn("Hpal", me, at(0, 0))
  local looks, bar: framehandle, shown = 0, nil :: any, 0
  local function count(f: framehandle, value: number): ()
    bar = f
    shown = value
    BlzFrameSetSize(f, value, 0.012)
  end
  local view = run("view", function()
    show(me, { texture = BACK, x = 0.25, y = 0.12, wide = 0.26, high = 0.12, parts = {
      {
        x = 0.02, y = 0.02, wide = 0.2, high = 0.012,
        texture = "ReplaceableTextures\\TeamColor\\TeamColor06.blp",
        sees = { { set = count, to = function()
          return 0.2 * GetWidgetLife(hero) / BlzGetUnitMaxHP(hero)
        end } },
      },
      { kind = "TEXT", x = 0.02, y = 0.04, wide = 0.2, high = 0.012, text = function()
        looks += 1
        return ("%.0f life"):format(GetWidgetLife(hero))
      end },
    } })
    wait(99)
  end)
  wait(0.3)
  check("the bar is full", math.abs(shown - 0.2) < 0.001, shown)
  SetWidgetLife(hero, BlzGetUnitMaxHP(hero) / 2)
  wait(0.3)
  check("it follows his life", math.abs(shown - 0.1) < 0.003, shown)
  check("it is looked at ten times a second", looks >= 5 and looks <= 8, looks)
  check("it can be seen", seen(bar))
  stop(view)
  check("and is gone with its script", not seen(bar))
end)

scene("a panel of another player's is not seen here", function()
  local frame: framehandle?, set = nil, 0
  local function mark(f: framehandle): () frame, set = f, set + 1 end
  show(other, { texture = BACK, wide = 0.1, high = 0.05, sees = { { set = mark, to = 1 } } })
  wait(0.3)
  check("nothing of it is looked at", frame == nil and set == 0, set)
end)

scene("what is in a frame is hidden with it", function()
  local hidden = false
  local inside, tip: framehandle, framehandle = nil :: any, nil :: any
  show(me, { texture = BACK, x = 0.3, y = 0.3, wide = 0.1, high = 0.05,
    hidden = function() return hidden end, parts = {
      {
        kind = "TEXT", wide = 0.1, high = 0.02, text = "inside",
        sees = { { set = function(f: framehandle) inside = f end, to = 1 } },
        tip = { texture = BACK, wide = 0.1, high = 0.05, sees = {
          { set = function(f: framehandle) tip = f end, to = 1 },
        } },
      },
    } })
  wait(0.2)
  check("it can be seen", seen(inside))
  check("a tooltip only with the mouse there", not seen(tip))
  hidden = true
  wait(0.2)
  check("it is hidden with the frame", not seen(inside))
  hidden = false
  wait(0.2)
  check("and comes back with it", seen(inside))
end)

scene("each button plays its own script", function()
  local clicks, buttons = { 0, 0 }, {} :: {framehandle}
  for i = 1, 2 do
    show(me, {
      kind = "GLUETEXTBUTTON", from = "ScriptDialogButton",
      x = 0.1 * i, y = 0.2, wide = 0.1, high = 0.03,
      text = function() return "Clicked " .. clicks[i] end,
      sees = { { set = function(f: framehandle) buttons[i] = f end, to = 1 } },
      click = function()
        wait(0.1)
        clicks[i] += 1
      end,
    })
  end
  wait(0.2)
  for _, i in ipairs { 1, 2, 2 } do BlzFrameClick(buttons[i]) end
  wait(3) -- a busy computer is late to tell of a click
  check("each its own", clicks[1] == 1 and clicks[2] == 2, table.concat(clicks, " "))
end)

scene("a button that is off by the time that its click is heard stays off", function()
  local clicks, button: framehandle = 0, nil :: any
  show(me, {
    kind = "GLUETEXTBUTTON", from = "ScriptDialogButton", wide = 0.1, high = 0.03, text = "Buy",
    sees = { { set = function(f: framehandle) button = f end, to = 1 } },
    click = function() clicks += 1 end,
  })
  wait(0.2)
  BlzFrameClick(button)
  wait(3) -- a busy computer is late to tell of a click
  check("one that is on stays on", clicks == 1 and isOn(button), clicks)
  BlzFrameClick(button)
  BlzFrameSetEnable(button, false)
  wait(3) -- a busy computer is late to tell of a click
  check("one that is off stays off", clicks == 2 and not isOn(button), clicks)
end)

scene("a bar is a frame that gets another width", function()
  local life, bar: framehandle = 0.1, nil :: any
  show(me, { texture = BACK, wide = 0.1, high = 0.01, sees = { {
    set = function(f, wide)
      bar = f
      BlzFrameSetSize(f, wide, 0.01)
    end,
    to = function() return life end,
  } } })
  wait(0.2)
  life = 0.04
  wait(0.2)
  local is = tonumber(ask(me, function() return tostring(BlzFrameGetWidth(bar)) end) or "") or 0
  check("as wide as it is to be", math.abs(is - 0.04) < 0.001, is)
end)

scene("a frame with only one of wide and high is told", function()
  show(me, { texture = BACK, wide = 0.1 })
  wait(0.3)
  local told = errors()
  check("once", #told == 1 and told[1]:find("both wide and high") ~= nil, told[1])
end)

scene("a mistake in what is shown is told once, and can't change the game", function()
  local u, looks = spawn("hfoo", me, at(0, 0)), 0
  show(me, { kind = "TEXT", wide = 0.1, high = 0.02, text = function()
    looks += 1
    KillUnit(u)
    return "x"
  end })
  wait(0.5)
  local told = errors()
  check("one error", #told == 1 and looks == 1, #told)
  local why = told[1] or ""
  check("that names the function", why:find("KillUnit changes the game") ~= nil, why)
  check("the unit lives", alive(u))
end)

scene("a panel that is shown again uses the frames that are there", function()
  local console = BlzGetFrameByName("ConsoleUIBackdrop", 0)
  local seen: {framehandle} = {}
  local panel = { texture = BACK, wide = 0.1, high = 0.05, parts = {
    { kind = "TEXT", wide = 0.1, high = 0.02, text = "inside", tip = { texture = BACK }, sees = {
      { set = function(f: framehandle) table.insert(seen, f) end, to = 1 },
    } },
  } }
  local function shown(): number
    local s = run("a while", function()
      show(me, panel)
      wait(9)
    end)
    wait(0.1)
    stop(s)
    return BlzFrameGetChildrenCount(console)
  end
  local first = shown()
  local last = 0
  for _ = 1, 5 do last = shown() end
  check("no new ones", first == last, `{first} and {last}`)
  check("the same one each time", #seen == 6 and seen[1] == seen[6], #seen)
end)

scene("what can't be shown as it is written is told", function()
  local function told(tree: Panels.Frame, what: string): ()
    show(me, tree)
    wait(0.1)
    local all = errors()
    check(what, #all == 1 and all[1]:find(what) ~= nil, all[1])
  end
  told({ texture = BACK, wide = 0.1, high = 0.1, click = function() end }, "goes through a picture")
  local text: any, set: any = { text = "a" }, { set = BlzFrameSetAlpha, to = 9 }
  told({ texture = BACK, wide = 0.1, high = 0.1, parts = text }, "parts is a list")
  told({ texture = BACK, wide = 0.1, high = 0.1, sees = set }, "sees is a list")
end)

scene("a frame with a text and no kind is a text", function()
  local f: framehandle = nil :: any
  show(me, { wide = 0.1, high = 0.02, text = "Hello", sees = {
    { set = function(made: framehandle) f = made end, to = 1 },
  } })
  wait(0.2)
  local says = ask(me, function() return BlzFrameGetText(f) end)
  check("it says so", says == "Hello", says)
end)
