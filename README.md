# Action Queue Display

A Project Zomboid Build 42 mod that shows your queued timed actions. Queue up drinking, eating and disassembling a
watch, and a row of icons appears in the bottom-left corner of the screen:

- the running action first, in a larger slot with a progress bar under it;
- the queued actions after it, in the order they will run, numbered;
- more than eight queued actions collapse into a `+N` slot.

The panel only appears when at least two actions are queued; a single action already has the vanilla progress bar.

Hover an icon to see the action's name. Click an icon to cancel just that action; the rest of the queue keeps going.

## How it works

The mod reads vanilla's `ISTimedActionQueue.queues` every frame and replaces no vanilla function, so it works next to
other mods, and actions added by other mods show up too (with a generic icon if they carry no item or recipe).

Icons come from, in order: the action's item, the recipe item, the craft recipe's icon, a UI icon for a few known
action types (walking, dismantling, building, sitting), and a generic gears icon.

Cancelling the running action: vanilla resets the whole queue whenever an action stops, so the mod takes the queued
actions out first, stops the running one, and adds them back once it has left the queue. If the next action can no
longer start (for example, its item was in the cancelled transfer), the rest of the queue is dropped, as vanilla does.

## Limits

- Local player 1 only; split-screen players get no panel.
- The panel position is fixed, 120 pixels above the bottom edge so it stays clear of the multiplayer chat box.

## Development

- `tools/fetch-umbrella.sh` once per clone downloads the type stubs used by the API check and `.luarc.json`.
- `tools/test.sh` runs the Kahlua subset check, the game API check and the busted specs (needs `lua51` and
  `lua51-busted`).
- `tools/deploy-dev.sh` copies `Contents/` into `~/Zomboid/Workshop/ActionQueueDisplay`, where the game picks it up as
  a local mod, together with `workshop/preview.png` and a `workshop.txt` built from `workshop/description.txt`, ready
  for the in-game Workshop uploader.
- `tools/make-release-art.py` (Python 3 and Pillow) draws the poster and the Workshop preview from
  `workshop/action-bar.png`, an in-game capture of the panel.
