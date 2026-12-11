# Cogwork

Block-programmable robots for Luanti, with **functions** and **packages**.
A new mod in the spirit of LWScratch (loosewheel): same idea, rewritten from
scratch, with new code, new textures and a different file format.

Works in Minetest Game style games, **Mineclonia**, **VoxeLibre**,
**Hades Revisited** and **Skyblock: Zero** (the recipe and the `@name` item
aliases adapt to the game).

Needs Luanti 5.9.0 or newer (`min_minetest_version` in `mod.conf`).

## Using a robot

Craft a robot, place it (it looks the way you look), right-click it.

- **Program tab**: the program is a sheet of lines made of blocks. Pick a
  command from the palette on the right: the category row scrolls sideways
  (flow, chat, move, world, items and parts, variables and values, conditions,
  machines and structure, functions), click a block to select it, change it with the
  options row or by typing into the value field (`Set` replaces the selected
  block, `Add after` inserts), or click an item to use it as a block. The
  toolbar under the sheet inserts, deletes, duplicates, indents and moves
  lines and blocks. The power button runs it; the second button keeps the
  area loaded while it works.
- **Text tab**: the same program as plain text (two spaces per indent level).
  Edit it there and press Apply.
- **Storage tab**: the robot's storage, 8 x 2 slots, 4 more for every Storage Upgrade (up to 40).
- **Structure tab**: armor, armor modification, power cells, power augmentation and
  the six upgrade slots (see below). The text beside the slots follows what you put
  in or take out, and the charge as it changes. The **Draw from it** buttons choose
  which of the two cells the robot draws power from first (the other when that one is empty).
- **Waypoints tab**: places with the way the robot faces there (north is +Z, east +X,
  south -Z, west -X): *Save here* keeps the robot's place and facing under a name,
  up to 32 per robot. They stay in the robot, also when it is dug up.
- **Examples tab**: ready programs to read and copy into the robot (*Use as my program*
  or *Add to my program*): an automatic farm, a crafter bot, a miner that comes home
  when full or low on power (made for a robot that starts on a charger), a worker that
  walks to its charger when the power runs low, recharges and comes back to carry on
  exactly where it stopped, and a patrol between waypoints. Their notes tell how to
  set each up.
- **Packages tab**: browse packages, copy one (or your own functions) to a
  disk, install a disk in the robot.
- **Settings tab**: name, public/private, whether everyone may talk to it (whisper with `/bot`, not edit it), whether it keeps stacks received from robots apart, and which robots may message it.
- You point at a robot's model: its hitbox is the shape of the robot, hover pad or drone. Right-click opens it. To pick one up, keep punching it (bare hand or a tool that digs it, a progress message shows), or press **Pick up this robot** in its Settings tab.
- Sneak + right-click a robot to go into it (see Inside a robot); sneak + punch a running one to stop it.
- **Cassette**: punch a robot with it to copy its program; sneak + right-click
  a robot to load it; right-click in the air for label and read-only.

Robots belong to whoever placed them (or are public). Digging respects
protection. A robot can be dug by hand in every supported game (by its owner, or anyone
if public); its program and name stay in the item and whatever was in its
storage comes out with it.

## The language

One command per line; lines indented further belong to the line above.

```
use mining
set rows = 3
repeat rows
  call tunnel 5
  turn right
if detect front @stone and contains @torch
  place up @torch
```

### Actions

| command | meaning |
|---|---|
| `move forward\|back\|up\|down` | move one block (`ok` tells if it worked) |
| `turn left\|right\|around` | turn |
| `dig <dir>` | dig; drops go to storage (or the world when full) |
| `place <dir> [item]` | place an item from storage (first node item if none) |
| `interact <dir>` | right-click the block (doors, buttons, ...) |
| `pull [item]` / `pull_stack [item]` | from the container in front into the robot |
| `put [item]` / `put_stack [item]` | from the robot into the container in front |
| `drop`, `drop_stack`, `trash`, `trash_stack` | into the world / destroy |
| `punch <dir> [item]` | with no item: pick up dropped items there, else hit the entity there bare-handed; with an item from storage: hit with that tool (it wears). Players are never hit |
| `craft <item>` | craft from the robot's storage |
| `waypoint_save name`, `waypoint_forget name` | remember the robot's place and facing under a name / forget it |
| `state_set name value`, `state_forget name` | keep a number or text in the robot / forget it (see Resuming after a restart) |
| `wait n` | wait n tenths of a second |
| `chat text` | message to the owner, no limits |
| `say text` | public chat message (limited per player, see Events) |
| `whisper player text` | private chat message to a player (limited per player) |
| `tell_bot name text`, `tell_bots text` | message to other robots (see Events) |
| `command text` | run a chat command as the owner, also while the owner is offline (see Commands as the owner); `command_reply` is its answer |
| `stop` | end the program |

`<dir>` is `front front_up front_down back back_up back_down up down`.
Without an item, `pull/put/drop/trash` take everything; with one, a single
item (`_stack`: a whole stack). Items can be `group:name`.

### Values and conditions

`entity <dir>` (name of the entity in that block, `""` if none), `counter` (loop turn, from 0), `ok` (did the last action work), `detect <dir>
[item]`, `node <dir>`, `contains [item]`, `fits [item]`, `count item`,
`pos_x pos_y pos_z`, `facing` (`north` `east` `south` `west`: north is +Z, east +X),
`player_online name`, `player_seen name`, `players_online`, `player_nth n`, `state_has name`, `state_get name` (0 when not kept), `waypoint_has name`, `waypoint_x name` (`_y` `_z`), `waypoint_facing name` (0 or `""`
for a waypoint that is not there), `battery_level`, `even n`, `odd n`, `floor n`, `length text`,
`random n`, numbers, `"text"`, items (`default:stone`, or `@stone`), `true`,
`false`, variables. Operators: `+ - * / %` (`+` joins text), `= != < > <= >=
matches`, `and or not`, brackets.

### Flow

`if cond` / `else` / `else if cond`, `loop cond`, `repeat n`, `forever`,
`break`, `continue`, `wait`, `stop`.

### Variables

`set x = expr`, `add x n`, `sub`, `mul`, `div`, `mod`, `join x text`. Names
cannot be command words.

### Functions

```
fn row n item
  repeat n
    place down item
    move forward

call row 5 @cobble
set s = call double 4      # in an expression
```

`call` takes its arguments as single blocks (use brackets for sums:
`call row (n + 1) item`; the last one may be a whole expression on a
statement line). `return value` gives a value back. Parameters and new
variables in a function are local; existing variables are still reachable.
Recursion works, 48 levels deep.

### Packages

A package is a library of functions. `use mining` makes its functions
available; `call mining.tunnel 5` works without `use`. Built in:

| package | functions |
|---|---|
| `movement` | `walk n`, `retreat n`, `rise n`, `sink n`, `bore n`, `patrol side` |
| `mining` | `tunnel n`, `shaft n`, `climb n`, `layer w d`, `quarry w d h` |
| `building` | `line n item`, `pave w d item`, `wall n h item` |
| `farming` | `plant_row n seed`, `harvest_row n`, `plant_field w d seed` |
| `storage` | `unload`, `load`, `take item n`, `give item n` |
| `math` | `abs min max sign clamp power` |
| `waypoint` | `save name`, `forget name`, `has name`, `x name` `y name` `z name`, `direction name`, `distance name`, `face name`, `go name`, `go_face name` |
| `players` | `online name`, `seen name`, `total`, `nth n` |
| `state` | `keep name value`, `has name`, `get name`, `get_or name other`, `forget name`, `bump name` |
| `pathfind` | `goto x y z`, `goto_entity name`, `start`, `start_entity`, `step`, `left`, `cancel` |
| `events` | `register_nodes`, `register_entities r`, `register_items r`, `register_chat`, `register_whisper`, `register_bot`, `register_gift`, `register_chatcommand`, `register_join_player`, `register_new_player`, `register_leave_player`, `register_timer t`, `register kind r handler`, `process`, `leave` |

`/cogwork packages`, `/cogwork package <name>`, `/cogwork items` list them.

Players make their own: write functions in a program, open the Packages tab,
name it, put a blank Package Disk in the robot's disk slot and press *My
functions to disk* (it writes onto the disk in the slot and uses no extra
disk). Put the disk in another robot's slot and *Install it*. A package may only contain `fn` and `use` lines.

### Events

A robot reacts to things instead of running a fixed route: register a handler
function by name for each kind of event, then call `events.process`, which
sits and handles events one at a time until a handler calls `events.leave`.

```
use events
fn on_item item count distance
  chat "dropped: " + item
fn on_chat player message
  if message matches "stop"
    call events.leave
call events.register_items 4 "on_item"
call events.register_chat "on_chat"
call events.process
```

| register | handler is called with |
|---|---|
| `events.register_nodes h` | `dir block change detail`: something changed in one of the six blocks next to the robot (`front back left right up down`), see below |
| `events.register_entities r h` | `name distance`: a non-item entity or a player came within `r` blocks |
| `events.register_items r h` | `item count distance`: a dropped item came within `r` blocks |
| `events.register_chat h` | `player message`: a public chat message |
| `events.register_whisper h` | `player message`: a private message, sent with `/bot <robot name> <message>` (quote names with spaces) |
| `events.register_bot h` | `from message`: another robot's message, `from` is `Owner/RobotName` |
| `events.register_chatcommand h` | `player command params`: a player ran a chat command, `command` without the `/` (not `/bot` and the others in `cogwork_chatcommand_hidden`, not commands robots run as their owner; limited per player like chat; the robot's owner needs the `cogwork_chatcommand_priv` privilege, `server` by default) |
| `events.register_join_player h` | `player`: a player joined the server |
| `events.register_new_player h` | `player`: a player joined for the first time (heard just before `join_player`) |
| `events.register_leave_player h` | `player timed_out`: a player left; `timed_out` is true when the connection was lost |
| `events.register_gift h` | `from item amount slot player`: another robot gave items (see Items between robots) |
| `events.register_timer t h` | `tick missed`: every `t` tenths of a second (like `wait`), see below |

**What a `nodes` handler hears** (`change`, `detail`; `block` is the node name):

| change | when | detail |
|---|---|---|
| `node` | the block was replaced | the name it had |
| `inventory` | a list in its inventory changed (chest, furnace, another robot) | the list's name |
| `timer` | its node timer started, stopped, or ran out and restarted | `started` `stopped` `restarted` |
| `state` | its machine switched | `on`, `off`, or the machine's own word |
| `power` | the charge of its battery, or of the batteries of its network, changed | percent |

The first scan after registering only learns what is there. Machines are read
through `sbz_power` (batteries, machines, network supply/demand), `technic`
(`<TIER>_EU_*` fields; a battery box's charge is known in eighths) and
`techage` (`state`, `delivered` and `load` of its node number), whichever of
them is installed. At most 8 changes are handled per scan.

To read a neighbour yourself (all give `-1` when unknown, `""` for
`machine_state` when the block is not a machine): `machine_state`,
`machine_power`, `machine_capacity`, `machine_level` (percent),
`machine_supply`, `machine_demand`, `network_level` (percent of the network's
batteries), `node_timer` (seconds left), `node_stock dir [item]` (items in its
inventory), each with a direction. `machine_switch front "off"` turns the
machine on or off (it respects protection). A robot that watches a battery can
tell another one:

```
use events
fn on_block dir block change detail
  if change = "power"
    if detail < 20
      tell_bot "Switcher" "off"
```

The other robot's `register_bot` handler then does `machine_switch front message`.

**The timer.** `events.register_timer t "h"` calls `h` every `t` tenths of
a second, counted like `wait`, while the robot sits in `events.process`, on top
of whatever else it listens for. `t` runs from `cogwork_event_timer_min` (1
second, so 10) up to 864000 (a day). The first tick comes `t` tenths after
registering: `register_timer 50 "h"` ticks every 5 seconds.
`tick` counts the ticks, 1, 2, 3 and on; `missed` is how many were skipped
just before this one, usually 0.

The timer is checked between handlers, so it never cuts into one. When a
handler (or a pause while the robot's block was not loaded) takes longer than
the interval, the timer fires once as soon as it can and keeps its beat; the
ticks it skipped show in `missed` rather than arriving in a burst. At most one
timer tick waits in the queue. A robot has one timer: registering it again
sets a new interval and starts counting from 1. For something slower, count
ticks:

```
use events
fn on_timer tick
  pull
  if tick % 10 = 0
    chat "still sorting"
fn on_chat player message
  if message matches "stop"
    call events.leave
call events.register_timer 60 "on_timer"
call events.register_chat "on_chat"
call events.process
```

Waiting costs the same trickle of power as any other `events.process`; each
tick costs what its handler does. A robot that starts again (after a restart,
or when it resumes) runs its program from the top, so it registers the timer
again and `tick` starts at 1: keep what must last with the `state` package.

A handler may declare fewer parameters than shown. Registering a kind again
replaces its handler. `entities` and `items` take a radius from 1 up to
`cogwork_event_max_radius` (6); the nearer to the limit, the longer between
scans (`radius / max * cogwork_event_max_interval`, 3 s at the limit, never
under 0.5 s), so a wide watch reacts slower. Events pile up to 32 per robot.

**Chat limits.** `chat` (to the owner) and robot-to-robot messages have none.
`say` (public) is limited per owner and `whisper` per target player, and the
`chat` and `whisper` events accept so many messages per sending player and
robot: `cogwork_chat_limit` (5) within `cogwork_chat_window` (10) seconds.
Over the limit, messages are dropped (`ok` is false for `say` and `whisper`).
A robot only hears private messages from its owner, or from anyone if it is
public.

**Robot to robot.** `tell_bot "Name" text` reaches the running robots of that
name which called `events.register_bot` *and* allow the sender; `tell_bots
text` reaches all of them. A robot always hears robots of its own owner; for
others the owner lists them in the Settings tab: `Player` allows all of that
player's robots, `Player/RobotName` one. Also in the Settings tab: who is
listening to this robot right now. In a program, `listeners` is how many and
`listener n` the name of the nth.

### Items between robots

`give_bot "Name" item [count] [player]` moves one stack at most (the first one of
that item, at most a full stack) into the storage of a running robot called
Name that called `events.register_gift` and allows the sender, like
`tell_bot`. `give_slot "Name" n [count]` does the same for storage slot n
(counted from 1). `ok` tells if it arrived; it fails when the receiver is not
listening, does not allow the sender, is out of room or has a full event queue.
The receiver's handler gets `from item amount slot player`.

A robot with **Keep stacks received from robots apart** on (Settings tab) puts
each gift in an empty slot and tags it with the player it is for (`player`, else
the tag the stack already had, else the sender's owner). The tag is item meta,
so stacks for different players never merge. Without the setting the items merge
into the storage as usual and lose the tag. In a program, `slots` is the number
of storage slots, `slot_item n`, `slot_count n` and `slot_for n` read a slot (`""`
or 0 when empty; `slot_for` is the tag, `""` for none). A storage robot looks
up what is whose, then hands a stack on with `give_slot`.

`untag_slot n` removes the tag from the stack in slot n, so it merges with
stacks that never had one (it ends up in the first stack of that item with room,
else the first empty slot, maybe not slot n). `ok` is false for an empty or
untagged slot.

`give_player "Player" item [count]` and `give_player_slot "Player" n [count]`
put one stack at most into the inventory of an online player and tell them
(within the private message limits). All or nothing: when it does not fit,
nothing moves. The tag is dropped. `cogwork_give_range` limits how far the
robot may be from the player (0, the default: any distance).

### Punching

`punch front` picks up the dropped items in the block in front, or hits the
entity there. `punch front default:sword_steel` takes that tool from the
robot's storage and hits with it (`group:sword` works too); the tool wears and
the punch waits the tool's full punch interval. A robot never hits players and
respects protection. With the owner online the owner is credited as the
puncher. `entity front` tells which entity is there, so an event handler can
check it is the one to attack:

```
use events
use pathfind
fn on_entity name distance
  if name = "mobs_animal:rat"
    call pathfind.goto_entity name
    punch front default:sword_steel
```

### Pathfinding

`use pathfind` and `call pathfind.goto x y z` (or `goto_entity "name"`, which
stops next to the nearest entity or player of that name, searching
`cogwork_path_entity_radius` blocks) plans a route and walks it. The robot
moves in the six axis directions and needs no floor. The result is `0` when it
arrived and `-1` when there is no way: a sealed target, terrain nobody has
loaded, a route longer than `cogwork_path_max_nodes` cells of search, or a
target that disappeared.

The route is planned again every `cogwork_path_replan` seconds and whenever a
move is blocked, because the world (and the entity) change.

To do things on the way, plan and step yourself: `pathfind.start x y z` (or
`start_entity`) returns the steps to go (`-1`: no way) and `pathfind.step`
moves once and returns the steps left (`0` there, `-1` failed); `left` is the
steps left and `cancel` forgets the route.

Unloaded terrain counts as a wall, **unless the robot has Forceload on**: then
it is assumed to be open and the robot goes anyway. As it walks the forceload
moves with it, and blocks it walks into are loaded from disk or generated
(waiting up to 10 seconds for that). If the server's forceload limit is
reached on the way, the robot keeps going but is no longer forceloaded.
A player may have `cogwork_max_persist` (1) robots forceloading at a time (-1: no
limit; players with the `server` privilege are not limited); the forceload button of
another one says so. When the owner has been offline for `cogwork_persist_offline`
(30) seconds, their robots stop forceloading (the button stays on) and load their
area again when the owner joins.
With `cogwork_max_persist = 0` only players with the `server` privilege can forceload:
at startup (and when `server` is revoked) the robots of everyone else stop forceloading and
their programs stop (a robot in unloaded land is loaded from disk to do it). `/cogwork_forceloads`
(`server` privilege) lists the forceloading robots and the engine's forceloaded blocks;
`/cogwork_forceloads enforce` applies the limit right away.

### Upgrades

Every robot has six upgrade slots (Structure tab). Without upgrades a robot can
be 1 block above the floor, the nearest block that is not free below it (`move`
refuses to go higher, and so does the pathfinder, which plans within the same
limit). A **Hover Upgrade** adds a block each (up to 7 with six), a **Flight
Upgrade** removes the limit. `height_limit` is the allowed number of blocks, `-1`
when flying. A robot **above the floor** (not standing on it) uses power while it runs:
`cogwork_hover_drain` (0.3) a second for every Hover Upgrade, `cogwork_flight_drain`
(1) with a Flight Upgrade or controller fly mode; the program stops when the cells are
empty. A Self-Generator gives 0.6 a second, so it keeps one or two Hover Upgrades
up but not a Flight Upgrade. Robots placed before upgrades existed get their slots when the
Structure tab is opened, and fall under the limit like any other.

A robot with a **Flight Upgrade** looks like a drone (its own model; it changes
as the upgrade goes in or out). The limit never keeps a robot from going down,
and next to a block it may hold on: it can go along a wall, and up from a cell
that has a block beside it, so a robot that dug a shaft with `mining.shaft`
climbs back out with `mining.climb`. The pathfinder plans with the same moves.

| upgrade | recipe |
|---|---|
| Hover | Skyblock: Zero: matter plates, a Simple Processor, an Emittrium Circuit and circuits. Other games: glass, steel and coal |
| Flight | Skyblock: Zero: four Hover Upgrades around two antimatter plates, two retaining circuits and an emittrium circuit. Other games: four Hover Upgrades, gold, diamonds and steel |

### Structure: armor, power and parts

Open the **Structure** tab: one **armor** slot, one **armor modification**
slot, two **power cell** slots and one **power augmentation** slot.

- **A robot only runs with armor and a power cell that has charge.** Without
  them it stays off (the power button and a program's start refuse, with the
  reason), and a running robot stops when the armor is taken out or the cells
  run dry. A robot item that was never placed (crafted, `/give`, creative) comes
  with a Basic Armor and one full Small cell the first time it is placed, and
  from then on the robot (and the item it is dug into) carries `no_emc` so the
  free parts cannot be turned into EMC; placing it again gives nothing more.
  Robots placed before this existed get the same starter parts, once.
- **Power cells** (tools, so the wear bar is the charge): Small 450, Medium 950,
  Large 1400, Huge 2200, Colossal 3200 operations. Every action costs power: a
  move 1, turn 0.5, dig 2, place 1, punch 2, craft 3, pull/put/drop 0.5, chat 0.2,
  a pathfinding step 1, waiting for events a trickle; queries are free. A new
  cell is full; the charge stays with the item.
- **Armor** (Basic 24, Reinforced 31, Heavy 38 durability) takes damage
  from other players' weapons (the weapon's damage, a sword hit of 6 costs 6; the
  owner's punches and cassettes do none) and **never breaks**: at no durability it protects nothing
  and the damage goes to the power cells. Liquids never hurt a robot.
- **Self-Repair Module** (armor modification) mends 1 durability every 5 seconds
  for 1 power (the lightest armor is whole again after two minutes).
- **Power augmentation:** the **Creative Capacitor** (creative only, no recipe)
  fills the cells at once and keeps them full, free power. The **Self-Generator**
  (very, very, very expensive: a Colossal cell wrapped in emittrium and
  antimatter, or six diamonds) charges **one** cell, the first that is not full,
  by `cogwork_generator_amount` (3) every `cogwork_generator_interval` (5, at
  least 5) seconds, also while the robot is off.
- **Combat Upgrade** (an upgrade slot part, somewhat expensive): `punch` may hit
  players, never the owner, only where pvp and damage are on and with the owner
  online (the owner is credited). Every Combat Upgrade after the first makes
  the punch reach one block further in its direction (it stops at a block in
  the way or a protected one), for players and other entities alike.

A program can change parts from its own storage: `install "armor_mod"`,
`install "augment"`, `install "cell"` (into a free cell slot) and the same with
`uninstall`. It can take out **one** cell only while another stays in, and never
the armor. `battery_level` and `armor_level` are percent (`armor_level` is -1
without armor), `cell_count`, `structure_item "armor"` (also `armor_mod`,
`augment`, `cell1`, `cell2`) the name in a slot.

### Chargers

A **Charger** is a block: a robot standing on top gets its power cells
charged, whether it runs or not. Every cell that is not full takes 25 units a
second, and a charger draws that for each cell it charges, so two cells draw
twice as much. A Creative Capacitor already keeps its cells full.

| charger | power comes from |
|---|---|
| **Charger** (`cogwork:charger`) | its source slot: a spare Power Cell (a tenth is lost moving the charge), or, with Technic, a **battery or energy crystal item** (1 EU is 0.1 units). No network needed |
| **LV Charger** | Technic LV network, 150 EU a second per cell: the network's batteries feed it |
| **MV Charger** | Technic MV network, 100 EU a second per cell: less for the same charge |
| **TA Charger** | Techage electric cable, 4 units per 2 second cycle per cell, from the network's pool |
| **Power Charger** | Skyblock: Zero power network, 12 a second per cell; with little power to spare it charges fewer cells |

Techage's batteries (Akkus) have no way to charge an item directly: they only
feed the network's pool through its cables, which is what the TA Charger takes
from. Every other charger is crafted from the plain Charger and a part of that
power system (Technic cable and casing, Techage cables, a processor in
Skyblock: Zero). The Technic and Techage chargers exist only when those mods
are installed.

### Inside a robot

**Sneak + right-click** a robot to go into it (you need access to it, as for the editor;
with `cogwork_rooms` off it opens the editor like a plain right-click). Every
robot you enter gets a room of its own: a lit steel chamber (16 x 10 x 16) far
away in the map, that goes with the robot (its id is in the robot and in its item
when dug) while the robot itself moves. The door leaves, next to the robot
(`/leave_robot` too). Whoever is inside keeps the robot's block loaded, and
comes out where the robot stood if it is dug.

- **Viewscreen**, on the far wall (8 x 5 blocks): what the robot sees, drawn as a
  picture. One ray per pixel from the robot's eye: every block exactly for the
  first 36, then coarser steps (2, 4, 8 blocks) out to `cogwork_view_range`
  (96), so far terrain shows. A hit takes the real average colour of the node's
  texture (the mods' texture files are read once, with a small PNG reader in
  `src/png.lua`), shaded by face, light and distance; sky above, haze where
  nothing is loaded. Blocks nobody is near are loaded from disk (never generated)
  as needed, and what was seen is kept for half a minute so the picture does not
  flicker as the engine unloads blocks. Players (blue) and other entities
  (orange) in range are drawn as boxes of their size, the 24 nearest, in front
  of the terrain behind them; dropped items and robots' own bodies are not. The picture is drawn in slices of 4 ms
  per server step, only while somebody is inside, every `cogwork_view_interval`
  seconds (2), `cogwork_view_width` x `cogwork_view_height` (64 x 40) pixels, and
  put on a screen entity as a `[png:` texture, the way ggraffiti draws its
  canvases. A line under the screen gives the robot's place and the way the camera
  looks (north is +Z, east +X, south -Z, west -X; with the camera's tilt). It works next to ggraffiti: its screen is its own entity, and the
  room is protected, so nobody sprays on the walls.
- A robot dug up takes its whole inventory along in its item (storage, armor, cells with
  their charge, augmentation, upgrades, disk) and has it back when placed: nothing is
  handed out when it is dug, and placing it gives no new armor or cell. (Contents too
  big for an item are handed to the digger as before.)
- The slots in the chest, bay and terminal windows are a copy of the robot's inventory
  made for you (the game only knows the robot's own slots near it, and the room is far
  away); what you move is checked by the robot's rules and done in the robot, and the
  window follows the robot when a program moves items or the cells run down.
- **Chest**: the robot's storage. **Structure bay**: armor, cells, augmentation and
  upgrades. **Terminal**: the program, to program a robot in peace. **Settings
  panel**: name, public, the allow list and the entrance lock. (All four are the
  editor, at its Storage, Structure, Program and Settings tab.)
- **Entrance lock** (Settings tab): who may go in with sneak + right-click. *Anyone who
  can use the robot* (the default, as before), *Owner and the players allowed
  here* (the players of the allow list: `Player` and `Player/Robot` both let
  `Player` in) or *Owner only*. Admins with `protection_bypass` always pass.
  Locking the room puts out whoever it no longer lets in. The lock goes with the
  robot when it is dug.
- **Controller**: forward, back, up, down, turn left, right and around, and run or
  stop the program. It drives like a program does: power cost, cooldown, height
  limit, protection; it will not drive a running robot. **Drive with the keys**
  closes the window and lets you drive with W S (forward, back), A D (turn), Space
  (up) and Shift (down); hold Space and Shift together for a moment to let go
  (so does the door, `/leave_robot` and leaving the game). While you do, you stand
  still and a line at the bottom shows the robot's place and power. **Fly mode**
  (a checkbox on the controller) keeps the robot from falling while it is being
  controlled (until 20 s after the last move); it falls again after that.
- **Camera controller**: turns and tilts the viewscreen's camera, by buttons or by
  the keys (A D turn, W S tilt, Space back to the front, hold Space + Shift to let
  go). The camera is saved with the robot (`view_yaw`, `view_pitch`) and looks up
  to 85 degrees up or down; the robot's own front, digging and moving do not change.

Rooms are out of the way of the room container mods. `area_containers` keeps its
rooms at the top of the map and Skyblock: Zero's room containers between y -28000
and -15000; Cogwork's are at the bottom (about y -29500), and each slot is checked
against Skyblock: Zero's room list. The two never run together; Cogwork runs
beside either of them. Rooms are protected from digging, building and painting.

### Storage

A robot holds 16 stacks (8 x 2). A **Storage Upgrade** (upgrade slot, six at
most) adds 4 stacks each: up to 40. It cannot be taken out while the slots it
gives hold items (empty them first); robots from before, which had 32 slots,
keep the slots up to their last item and shrink once those are empty.
Recipe: a chest between steel, copper and steel (matter plates, circuits and a
processor in Skyblock: Zero).

### The robot is an entity

What you see is an entity standing on the robot's block (`src/visual.lua`); the
block itself is invisible and is the robot's body for the game (its storage,
program, forceload, protection and your hand). The entity shows the robot,
hover or drone model with its face lit while it runs, turned the way the robot
faces, and glides when the robot moves or falls. A **drone's four rotors are
entities of their own and spin while it runs**, and stop when it stops. A robot
that flies or hovers (a free block under it) gives off a few **thruster
particles** (`cogwork_particles`). Entities are not saved: they are made again
when the block loads, and one whose robot is gone removes itself. Robots are not
entities to each other: `entity`, `punch` and the entity event skip them.

### Hover model, gravity and water

A robot that is not a drone and has a free block under it is drawn with the
**hover model** (no treads, thrusters under it); it goes back to the rolling
model as soon as there is a block under it again. The model follows moves, a
dug or placed floor, start and stop.

**Gravity.** A robot that is not running falls to the floor, a block at a time.
It only falls when there is a floor (or water to float in) within
`cogwork_fall_range` blocks (128) below it: robots over the void stay where they
are. Turn it off with `cogwork_gravity`. A running robot stays where its program
puts it.

**Liquids.** A robot may be in any liquid (water, lava, oil, the chemicals of Skyblock: Zero;
liquids never hurt it); it is then *flooded*, like a waterlogged block (the
robot's infotext says so). It remembers the water of its block, puts
it back when it moves on and when it is dug, and an empty bucket right-clicked
on a flooded robot fills with that liquid instead of opening the robot (Minetest
Game's `bucket`, Mineclonia's and VoxeLibre's `mcl_buckets`, Skyblock: Zero's
empty Fluid Cell, for every liquid those know; another bucket mod
can call `cogwork.register_bucket({ empty = "mod:empty", filled = function
(source) return "mod:full" end })`). 

`robots_can_float` (`cogwork_robots_can_float`, on by default): a stopped robot
drops into the liquid and floats in it, not above it. Off, it sinks to the
bottom. In the height limit, water holds a robot up only when robots can float.

### Item aliases

`@stone @cobble @dirt @sand @gravel @glass @planks @log @sapling @torch @chest
@coal @stick @steel @copper @tin @gold @diamond @clay @paper @book` resolve
to the item of the game being played, so a program written in one game runs in
another. (`/cogwork items` shows what they are here.) Skyblock: Zero has no
stone or wood, so those fall back to its matter blob.

## For modders

```lua
cogwork.register_package({
    name = "tree_farm", title = "Tree farm", description = "...",
    source = "fn plant\n  place down @sapling\n",
})

cogwork.register_command({
    name = "scan", kind = "query", category = "check",
    args = { { type = "dir8" } },          -- dir8 dir4 turn val name; val may be optional = true
    run = function (ctx, dir) return ctx.bot:node(dir) end,
})
```

Actions return `ok, delay_seconds`. `ctx.bot` is the robot (`pos`, `owner`,
`inv()`, `target(dir)`, ...). Programs can only call registered commands.

## Settings

See `settingtypes.txt`: scheduler interval, action and move delays, public
chat, event radius and scan speed, chat limits, item `on_place` handlers, path search limit, re-plan interval and entity search radius, resume on start (off by default: robots
stop when the server restarts), statements per tick.

## Tests

- `luajit test/run.lua` - the language (needs LuaJIT or Lua 5.1; no engine).
- `test/ingame/run.sh <game>` - the robot, packages, forms and recipes on a
  throwaway world in the `luanti` docker image (`minetest_game`, `mineclonia`,
  `mineclone2`, `hades_revisited`, `skyblock_zero`).
- `python3 tools/gen_textures.py` redraws every texture and `src/icons.lua`.

## Who is online

`player_online "Alice"` is true while that player is connected. `player_seen "Alice"` is
the seconds since the player was last online: 0 when online now, -1 when never seen
leaving (players are known from the time this was installed on). `players_online` counts
the players online and `player_nth n` names the n-th (from 1, in alphabetical order, `""`
when there is none). The `players` package wraps them: `online`, `seen`, `total`, `nth`.
Names are written exactly, capital letters count.

## Resuming after a restart

A running program cannot be saved in the middle (it is a coroutine), so a robot that
resumes starts its program from the first line. Two parts make that useful:

- **Settings tab, *Resume after a restart*** (per robot; the server setting
  `cogwork_resume_on_start` does it for every robot). A robot that was running when
  the server stopped starts again when its block loads (at once when it keeps its
  area loaded). A robot you stopped stays off.
- **Kept values**: `use state`, then `call state.keep "step" 3`, `call state.get_or "step" 0`,
  `state.has`, `state.forget`, `state.bump "runs"`. Up to 32 values (numbers or text of
  200 characters) stay in the robot, also when it is dug up. Start the program by asking
  where it was:

```
use state
set step = call state.get_or "step" 0
loop step < 10
  move forward
  set step = step + 1
  call state.keep "step" step
```

## Commands as the owner

`command "time 7000"` runs a chat command with the owner's name and privileges, also
when the owner is not online. `ok` tells whether it ran, `command_reply` what it
answered or why it was refused.

- The owner switches it on per robot (Settings tab, *Run commands as me*). While it
  is on only the owner (or a player with the `server` privilege) can use or program
  that robot, public or not. It goes with the robot item only for the same owner.
- The owner's privileges decide, as for a typed command. A command that needs its
  player online fails by itself when the owner is away.
- A command can refuse robots with `allow_bot = false` in its definition. The
  server never runs the commands in `cogwork_command_denylist` (`grant`, `revoke`,
  `shutdown`, `set`, ... by default). Mods that cancel commands are asked first.
- One command per `cogwork_command_interval` seconds and robot, each one logged.
  `cogwork_owner_commands = false` turns the feature off for the server.
