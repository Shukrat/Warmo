# Warmo

A World of Warcraft addon for booking warlock summons, and for giving them.

Warmo is a modified version of [Wuber](https://github.com/WuberAddon/wuber) 3.0.3 by Anita Lift. It uses the same network, so people on Warmo and people on Wuber can see and book each other. Only run one of the two. It isn't made or supported by Anita Lift.

## Installing from this repo

Clone it into your `Interface/AddOns` folder as `Warmo`, or link that folder to your clone. Type `/warmo` in game.

## License

GNU General Public License, version 3 only. See `LICENSE` and `NOTICE`. `CHANGES.md` lists what is different from Wuber.

## What's in here

- `Core`, `Net`, `Drive`: the network and the driving, mostly Wuber's code
- `Kit`: Warmo's window
- `art`: where the pictures and the CurseForge page come from
- `Dev`: checks that run outside the game. They need the fake game in the `tests` and `tools` folders of Wuber's repo (see the top of `Dev/smoke.lua`)
