# Cosmic Carnival

An open world life sim set in Wubbland. Made with **Godot 4.7.2**.

This is the **first playable slice**: one day (and beyond) as the restaurant worker, in a gray-boxed downtown.

## What's in this slice

- Downtown main street, the Riverwalk, and five buildings you can enter: your home, Bean There, Wax & Bass, Suds (laundromat) and the library
- A chase camera, a touch joystick (phone), and keyboard and mouse (PC)
- The clock: 1 in-game hour = 1 real minute, so a day is 24 minutes. The phone is the only clock
- The worker's routine: breakfast (7 to 10 AM) and dinner (5 to 8 PM) shifts at Bean There. Miss 3 and Marta fires you
- The dishes mini game: wet the plate, pump soap, scrub with a back-and-forth drag, then rinse. Murky sink water makes spotty plates (smaller tips), so change it now and then
- Side jobs, each a mini game that takes an in-game hour: folding laundry at Suds for Gus (swipe), shelving books at the library for Iris (drag each book from the returns cart onto the right shelf)
- Early side quests: Pip's lost record crate (return it, or sell it to Juno), and Iris's three overdue books (Marta, Gus and Officer Hale)
- Townspeople on daily schedules: Marta, Juno, Officer Hale, Gus, Tank, Pip, Iris, Dee, Rook and Biscuit the cat
- Karma (hidden) that changes with your choices, including how you answer Officer Hale
- Buying a Carnival ticket from Juno ($40) once she trusts you
- Sleeping after 8 PM. The game saves when the next day starts

## How to run it on Windows

1. **Get the files.** Download the project (the zip from the project files, or **Code > Download ZIP** on GitHub) and unzip it somewhere easy, like `Documents\cosmic-carnival`.
2. **Open it in Godot.** Start Godot 4.7.2. In the Project Manager, click **Import**, pick the `project.godot` file inside the folder, then click **Import & Edit**.
3. **Install Dialogue Manager** (needed for every conversation):
   1. At the top of the editor, click the **AssetLib** tab.
   2. Search for **Dialogue Manager** (by Nathan Hoad) and click it.
   3. Click **Download**, then **Install**. Keep only the `addons/dialogue_manager` folder ticked.
   4. Go to **Project > Project Settings > Plugins** and tick **Enabled** next to Dialogue Manager.
   5. If Godot asks to restart, say yes.
4. **Play.** Press **F5** (or the Play button at the top right).

## Controls

| Action | PC | Phone |
| --- | --- | --- |
| Move | WASD or arrow keys | Left side of the screen (drag) |
| Run | Hold Shift | Push the stick past the ring, or tap RUN |
| Look around | Hold the right mouse button and move | Drag on the right side of the screen |
| Use / talk / enter | E, or click the button | Tap the button |
| Phone | P or Tab | PHONE button |
| Dishes: soap / rinse / change water | 1 / 2 (or Space) / 3, drag to scrub | Buttons, drag to scrub |
| Folding | Arrow keys or WASD | Swipe |
| Shelving | Drag with the mouse, or 1 to 5 | Drag the top book to a shelf |
| Debug overlay (karma, flags) | F3 | |
| Skip ahead 1 hour (test builds) | F4 | |

## Things to try

- Talk to Marta inside Bean There before 8 AM and start your shift
- Sit near Dee and Rook in the morning and LISTEN. They know where to get tickets
- Find Wax & Bass behind Suds (opens 10 AM) and win Juno over
- Answer Officer Hale honestly, vaguely, or with a lie, and watch the debug overlay (F3)
- Return the wallet on the sidewalk, or keep the cash
- Pet Biscuit on the Riverwalk, or buy a treat from Marta first
- Ask Gus at Suds for work, then fold at the table in the middle (Suds is open 7 AM to 10 PM)
- Ask Iris at the library (9 AM to 6 PM) for work, and whether she needs anything else
- Talk to Pip at the bus stop (Days 1 to 3), then check the lost and found at Suds
- Catch Tank at Suds in the afternoon (Days 1 to 4)
- Use the library computer to look up the Carnival

## Project layout

```
autoload/   Clock, Money, Karma, Story, Routine, SaveGame (always running)
player/     the player and the chase camera
npcs/       the shared NPC script, schedules (npc_data.gd), and the Talk helper
world/      the world, area layouts (areas.gd), gray-box kit, interactables
ui/         HUD, phone, touch joystick
minigames/  dishes
dialogue/   Dialogue Manager scripts for every character
art/        cel-shaded materials and placeholder characters
tests/      headless smoke test and a screenshot script
```

## Tests

From the project folder, with Godot on your PATH:

```
godot --headless --script res://tests/smoke_test.gd
```

It builds the world, loads every area, works a shift and the side jobs, checks karma, Hale's answers and alarms, and saves and loads.

```
godot --headless --script res://tests/minigames_test.gd
```

It plays the dishes, folding and shelving mini games with a scripted player.

## Not in this slice yet

Character creator, the student and artist roles, vehicles and the bus, the rest of Wubbland, real art and sound, and story past Day 1. See the build plan for the order these arrive.
