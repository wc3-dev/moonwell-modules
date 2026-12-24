-- Panels: frames that one player sees, with other frames in them.

type Shown = string | number | (() -> any) -- a value, or a function looked at again and again
export type Frame = {
  kind: string?, from: string?, -- any of the game's frame types, and a template of the game's
  -- the point that is put on the same one of the frame around it, or x to the right and y down
  point: framepointtype?, x: number?, y: number?, wide: number?, high: number?,
  text: Shown?, texture: Shown?, hidden: (boolean | (() -> boolean))?,
  click: (() -> ())?, parts: {Frame}?, tip: Frame?,
  sees: {{ set: (framehandle, any) -> ...any, to: any }}?, -- any other setting of a frame
  [string]: never,
}
type Made = { frame: framehandle, name: string }
type Follow = { frame: framehandle, set: (framehandle, any) -> ...any, to: any, last: any }

local BLANK = "UI\\Widgets\\EscMenu\\Human\\blank-background.blp"

-- What is in this frame of the game's can stand anywhere in a wide window.
local function console(): Made
  return { frame = BlzGetFrameByName("ConsoleUIBackdrop", 0), name = "panels" }
end

-- Destroying a frame can crash the game: they are hidden and used again. A frame stays tied to the
-- one it was made in, so it is used again in that one only, and by one that sets the same things of
-- it, so that nothing is left of the last. Its name says which it is, and so the code that a save
-- brings finds it.
local spare: {[string]: { count: number, names: {string} }} = {}
-- the game's own settings, as names have them
local SETS: {[any]: string} = {
  [BlzFrameSetAlpha] = "alpha", [BlzFrameSetScale] = "scale", [BlzFrameSetEnable] = "enable",
  [BlzFrameSetTextColor] = "color", [BlzFrameSetVertexColor] = "tint", [BlzFrameSetValue] = "value",
  [BlzFrameSetStepSize] = "step", [BlzFrameSetTextSizeLimit] = "limit",
}
local clicks: {[string]: Event<player>} = {} -- by the button's name

local loads = 0 -- a loaded game has lost its frames: then all are made again
local loaded = event("a load", function(t) TriggerRegisterGameEvent(t, EVENT_GAME_LOADED) end,
  function() return true end)
loaded():on(function()
  loads += 1
  spare, clicks = {}, {}
end)

local function frame(p: Frame, parent: Made): Made
  if (p.wide == nil) ~= (p.high == nil) then error("a frame has both wide and high, or none", 0) end
  local kind, from = p.kind or "BACKDROP", p.from or ""
  local key, load = `{parent.name} > {kind} {from}`, loads
  if p.texture ~= nil then key ..= " texture" end
  if p.text ~= nil then key ..= " text" end
  if p.wide then key ..= " size" end
  for _, s in ipairs(p.sees or {}) do
    if s.to ~= nil then key ..= " " .. (SETS[s.set] or "own") end
  end
  local pool = spare[key] or { count = 0, names = {} }
  spare[key] = pool
  if #pool.names == 0 then
    pool.count += 1
    pool.names[1] = `{key} #{pool.count}`
  end
  local name = table.remove(pool.names) :: string
  local f = BlzGetFrameByName(name, 0) or BlzCreateFrameByType(kind, name, parent.frame, from, 0)
  -- until it has its own: one without a texture is green
  if kind == "BACKDROP" and from == "" then BlzFrameSetTexture(f, BLANK, 0, true) end
  if p.text ~= nil then BlzFrameSetText(f, "") end
  atEnd(function()
    if load ~= loads then return end
    BlzFrameSetVisible(f, false)
    table.insert(pool.names, name)
  end)
  return { frame = f, name = name }
end

-- The game crashes once a second frame gets the same tooltip. So each frame keeps a blank one for
-- good, which the game shows while the mouse is on it, and what a map shows is made in that.
local function tooltip(of: Made): Made
  local name = of.name .. " tip"
  local made = BlzGetFrameByName(name, 0)
  if not made then
    made = BlzCreateFrameByType("BACKDROP", name, console().frame, "", 0)
    BlzFrameSetTexture(made, BLANK, 0, true)
    BlzFrameSetAllPoints(made, of.frame)
    BlzFrameSetLevel(made, 100000)
    BlzFrameSetTooltip(of.frame, made)
  end
  return { frame = made, name = name }
end

local function clicked(button: Made): Event<player>
  clicks[button.name] = clicks[button.name] or event("click", function(t)
    BlzTriggerRegisterFrameEvent(t, button.frame, FRAMEEVENT_CONTROL_CLICK)
  end, function() return GetTriggerPlayer() end)
  return clicks[button.name]
end

local function make(p: Frame, parent: Made, level: number, follow: {Follow}): Made
  local made = frame(p, parent)
  local f, point = made.frame, p.point or FRAMEPOINT_TOPLEFT
  BlzFrameClearAllPoints(f)
  BlzFrameSetPoint(f, point, parent.frame, point, p.x or 0, -(p.y or 0))
  if p.wide and p.high then BlzFrameSetSize(f, p.wide, p.high) end
  BlzFrameSetLevel(f, level) -- a list's later parts are over the earlier ones
  BlzFrameSetVisible(f, true)

  local function see(to: any, set: (framehandle, any) -> ...any)
    if to ~= nil then follow[#follow + 1] = { frame = f, set = set, to = to, last = nil } end
  end
  see(p.texture, function(_, value) BlzFrameSetTexture(f, value, 0, true) end)
  see(p.text, function(_, value) BlzFrameSetText(f, tostring(value)) end)
  see(p.hidden, function(_, value) BlzFrameSetVisible(f, not value) end)
  for _, s in ipairs(p.sees or {}) do see(s.to, s.set) end

  local click = p.click
  if click then
    clicked(made)():on(function(player)
      only(player, function() -- else a clicked button keeps the keyboard
        local on = BlzFrameGetEnable(f) -- it may be off by the time that the click is heard
        BlzFrameSetEnable(f, false)
        BlzFrameSetEnable(f, on)
      end)
      click()
    end)
  end
  for i, part in ipairs(p.parts or {}) do make(part, made, i, follow) end
  if p.tip then make(p.tip, tooltip(made), 1, follow) end
  return made
end

-- The player's whole window, however wide it is. The game's own frames fill the middle of it.
local shape = 16 / 9
local WINDOW: Frame = { texture = BLANK, sees = { {
  to = function()
    local wide, high = BlzGetLocalClientWidth(), BlzGetLocalClientHeight()
    if high > 0 then shape = wide / high end -- a window that is minimized has none
    return shape
  end,
  set = function(f, shape)
    BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPLEFT, 0.4 - 0.3 * shape, 0.6)
    BlzFrameSetAbsPoint(f, FRAMEPOINT_BOTTOMRIGHT, 0.4 + 0.3 * shape, 0)
  end,
} } }

local Panels, shown = {}, 0

---Shows a frame and its parts to one player for as long as the running script lasts.
function Panels.show(player: player, tree: Frame): ()
  shown = shown % 99999 + 1 -- under the tooltips
  local level = shown -- the last one shown is on top
  each(function() return { loads } end):run("show", function()
    local follow, load = {} :: {Follow}, loads
    local window = make(WINDOW, console(), level, follow)
    make(tree, window, 1, follow)
    BlzFrameSetVisible(window.frame, false) -- every computer makes it, and one shows it
    only(player, function() BlzFrameSetVisible(window.frame, true) end)
    while load == loads do -- else these frames are lost
      only(player, function()
        for _, f in ipairs(follow) do
          local to, value = f.to, f.to
          f.to = f.last -- so that a mistake in it is told once
          if type(to) == "function" then value = to() end
          if value ~= f.last then f.set(f.frame, value) end
          f.to, f.last = to, value
        end
      end)
      wait(0.1)
    end
  end)
end

return Panels
