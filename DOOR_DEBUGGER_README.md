# Door debugger patch

Prepared against the `main` branch of `nitnatfiftifant/SurvivalHorrorDemo` as inspected on 2026-12-24.

## Files to replace / add

Replace these files:

- `levels/level.gd`
- `scenes/world/door/door.gd`
- `scenes/world/room/room.gd`

Add this file:

- `components/door_debugger.gd`

No existing `.tscn` files or `project.godot` settings need to be changed. Existing doors that still use `connect_door` continue to work through the legacy fallback.

## Setting up a new door connection

On the source door, set:

- `door_id`: a unique ID within the current Level, for example `west_hall_to_storage`.
- `target_door_id`: the effective ID of the destination door, for example `storage_to_west_hall`.
- `use_linked_transition`: leave enabled for a normal room transition.

The target door's `ExitPoint` is where the player appears. IDs are case-sensitive. Duplicate IDs are displayed as conflicts and do not resolve to an arbitrary door.

When `door_id` is blank, the debugger displays an automatic ID derived from the door's path inside the current Level. This helps inspect old scenes, but it changes if the node is renamed or moved. Use explicit IDs for new connections.

## Debugging

- On level start, a full door registry report is printed to the Output panel.
- Press **F8** while running the level to open or close the in-game Door Debugger. If rooms or doors are added dynamically, call `Level.rebuild_door_registry()` after the changes.
- Each activation and successful/failed transition is added to the recent event log and printed to Output.
- The debugger reports missing IDs, duplicate IDs, missing rooms, and missing `ExitPoint` nodes. These are diagnostic states; they do not stop the level from running.

## Custom doors and triggers

Set `use_linked_transition` to `false` to disable the built-in room transition. The door still emits `activated(door)` when activated, so a custom script can connect to that signal and run its own behavior. Other scripts can also call `door.activate()` directly, for example from a trigger.

The old exported `connect_door` field remains only as a migration fallback. If `target_door_id` is set, it takes priority; an invalid ID will not silently fall back to `connect_door`.

## Validation note

The source was reviewed against the current repository scripts and scene structure. A Godot executable was not available in the working environment, so this patch has not been run through the Godot editor or runtime parser here.
