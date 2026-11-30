# WePlay: Peace in Our Time

A Factorio 2.1 mod that stops biters and pentapods from expanding into land you've cleared.

Mod portal: https://mods.factorio.com/mod/WePlayPeaceInOurTime

## How it works

- When the last enemy spawner or worm in a chunk is destroyed, that chunk is marked as protected, along with any neighboring chunks (within the peace radius) that have no spawners or worms left.
- Expansion parties that arrive at a build site in a protected chunk are given a wander command instead (`on_build_base_arrived`).
- Any spawner or worm still built in a protected chunk is removed immediately (`on_biter_base_built`).
- Everything is event-driven, with no `on_tick` handler. Protected chunks are stored per surface in `storage.cleared`.

## Settings (runtime, map-wide)

| Setting | Default | Description |
|---|---|---|
| `weplay-peace-radius` | 1 | Chunks around a cleared nest to check and protect (0–8). |
| `weplay-peace-require-player-kill` | true | Only nests destroyed by a player force claim land. |
| `weplay-peace-redirect-settlers` | true | Send settlers arriving in protected land off to wander. |
| `weplay-peace-notify` | false | Chat message with a map pin when an expansion is stopped. |
| `weplay-peace-debug` | false | Chat message when chunks are added to the protected list. |

## Commands

- `/peace-status`: protected chunk count on the current surface and total expansions stopped.
- `/peace-show`: highlights protected chunks for 10 seconds.
- `/peace-reset`: (admin) clears protected chunks on the current surface.

## Files

- `control.lua`: runtime logic and commands
- `settings.lua`: mod settings
- `locale/en/locale.cfg`: English strings
- `changelog.txt`: version history

## Installing from source

Copy this folder into your Factorio `mods` directory, renamed `WePlayPeaceInOurTime`, or zip it as `WePlayPeaceInOurTime_<version>.zip` with the files inside a top-level folder.
