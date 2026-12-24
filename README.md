# Moonwell modules

The things in the game, for maps on the
[Moonwell core](https://github.com/wc3-dev/moonwell-core): each kind of thing is a module of its
own, and a map brings in those that it uses.

| Module | |
|---|---|
| [places](places/manual.md) | Points and regions, how far apart things are, models shown there |
| [units](units/manual.md) | Making and finding units, the code of a type, armor and the like |
| [combat](combat/manual.md) | Changing a hit, a shield, what happens when a unit is hurt |
| [spells](spells/manual.md) | Abilities that do what your code says |
| [items](items/manual.md) | What items do for the unit that has them |
| [panels](panels/manual.md) | Frames that one player sees |
| [moves](moves/manual.md) | Leaps and dashes |

## Using one

Copy its folder, and those of the modules that it needs, into `modules/` in your map's folder. Or
say in the map's `mw.json` where this folder is: `"modules": "../moonwell-modules"`.

```lua
local Units = require "@units"
```

## What a module is

A folder with an `init.luau`, written like the code of a map: with the core's words, the game's
functions and other modules. The core knows of none, so a module can be read, changed, replaced or
left out without anything else.

- It is about one kind of thing, and that thing is in no other module.
- What it makes goes with the running script, as everything does.
- `instead.txt` lists the game's functions that it takes over, with what to use.
- `manual.md` is all that there is to read about it, and `test/scenes/` plays all that it promises.

`check.ps1` sees to the last two, and to its size: at most 200 lines of code. It looks for the core,
with its tool built, in `moonwell-core` beside this folder.

## What is where

| | |
|---|---|
| `test/` | A map with all of them, and their scenes: `mw scene` in it |
| `testsave/` | A map that saves and loads a game: `mw scene` in it |
