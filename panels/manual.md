# Panels

Frames that one player sees, with other frames in them. It needs no other module.

```lua
local Panels = require "@panels"

Panels.show(Player(0), {
  texture = "UI\\Widgets\\ToolTips\\Human\\human-tooltip-background.blp",
  x = 0.05, y = 0.08, wide = 0.2, high = 0.06, parts = {
    { kind = "TEXT", x = 0.01, y = 0.01, wide = 0.18, high = 0.012,
      text = function() return ("Life %.0f"):format(GetWidgetLife(hero)) end },
    { kind = "GLUETEXTBUTTON", from = "ScriptDialogButton", x = 0.01, y = 0.025, wide = 0.08,
      high = 0.03, text = "Heal", click = function() SetWidgetLife(hero, 9999) end },
  },
})
```

| Name | |
|---|---|
| `Panels.show(player, frame)` | Shows a frame to one player for as long as the script lasts |

Any field of a frame can be left out:

| Field | |
|---|---|
| `kind`, `from` | One of the game's frame types, and a template of the game's or your own |
| `x`, `y` | Right and down from the frame around it. The screen is 0.6 high |
| `wide`, `high` | Its size: both, or none if its template has one |
| `point` | Another corner to count from, on both: `FRAMEPOINT_BOTTOMRIGHT` |
| `text`, `texture`, `hidden` | A value, or a function that is looked at ten times a second |
| `click` | A script that plays on every computer when the player clicks |
| `parts` | The frames in it: a later one is over the earlier ones |
| `tip` | A frame that shows while the mouse is on this one, a text or a button |
| `sees` | Any other setting: `{ { set = BlzFrameSetAlpha, to = 140 } }` |

A frame without a `kind` is a `TEXT` if it has a `text`, and else a `BACKDROP`, which is a picture.
A click goes through a picture, so a `click` on one is refused: a `GLUEBUTTON` takes it. So is a
`kind` that begins with `SIMPLE`, which the game shows to every player, and `CONTROL` and `DIALOG`,
which close it. A bar can be a `BACKDROP` that gets another width:
`sees = { { set = function(f, w) BlzFrameSetSize(f, w, 0.01) end, to = wide } }`. An alpha counts
for the parts of a frame too, unless they have their own.

`x` and `y` of the outermost frame count from the corner of the player's window, however wide that
is. The functions run on that player's computer alone, so they can look at the game, not change it.
One that gives nil shows nothing, and one that fails is told, and not asked again. A click counts
for the panel that the player saw, and its script ends with that: what is to outlast it, start with
`detach`.

To destroy a frame can crash the game: they are hidden, and used again by a frame that sets the same
things. So what a function of your own in `sees` has done to a frame can still be there. A panel is
there again in a game that was saved and loaded. For a template of your own the map reads its file
with `BlzLoadTOCFile` as it begins, and once more at `EVENT_GAME_LOADED`: a game that has just been
started doesn't know it yet.

The game's own interface lies over all panels. `ShowInterface(false, 0)` hides both, and
`BlzHideOriginFrames(true)` only the game's.
