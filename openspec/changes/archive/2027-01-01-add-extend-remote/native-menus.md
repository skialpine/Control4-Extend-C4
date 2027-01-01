# Control4's own remote menus

What Control4's drivers send to an SR-250 (OS 4.3.0) and an SR-260 (OS 3.4.3),
read from Director's log between 2026-12-30 and 2027-01-01. Extend Remote follows this, except where a
line says otherwise. Lines marked "not seen" still need a recording.

## When messages are sent

- **Remote starts:** "Initializing...", eleven symbols (`c4.ln.ci <slot> <6
  bytes>`), an empty notice, the language and the time.
- **Beep while asleep:** `c4.zr.fr` goes out once, at once. The controller keeps it
  until the remote looks for messages, about once a minute. Seen with Control4's
  own driver on OS 4.3 and with a driver on OS 3.3 (2026-12-31).
- **Remote wakes** (`c4.zr.mot`): the time and the room line, also when nothing
  changed. A menu that was open is gone.
- **Navigators refreshed:** the language, "Loading Room...", the room line, a
  command to close the open menu, the time and the room line. No menus.
- **A key that opens a menu:** the title, the number of entries and the selected
  one. The remote then asks for the entries.
- **An entry changes:** `c4.ln.si <menu> <index> "text"` replaces that entry. A
  menu whose number of entries changes is sent again.

## Symbols

SR-250 text uses a backslash and a character. SR-260 text uses one byte.

| SR-250     | SR-260 | Meaning                                    |
| ---------- | ------ | ------------------------------------------ |
| `\<` title | 0x81   | The menu has one above it (SR-260: always) |
| `\c`       | 0x82   | The entry opens a menu                     |
| none       | 0x01   | Text, or an entry that acts                |
| `\0`       | 0x03   | The current choice, or a setting that is on |
| not seen   | 0x02   | A line of text that can't be chosen        |
| `\1`       | 0x0a   | A light that is on                         |
| `\2`       | 0x0b   | A light that is off                        |
| `\5`       | 0x19   | A closed sensor or relay                   |
| `\6`       | 0x18   | An open sensor or relay (SR-260: not seen) |
| `\5`       | 0x17   | A locked lock                              |
| `\6`       | 0x16   | An unlocked lock                           |

A lock wired through its relay (`relaysingle_doorlock_c4.c4i`) is locked while
the relay is open: `RelayState` is 0. `OPEN` locks it and `CLOSE` unlocks it,
measured on 2026-12-31.

## Menus

With a menu open, volume and channel keys still go to the room. Number keys don't,
also where the menu has no use for them, such as a setpoint.

Back returns to the menu above with the same entry selected. An empty menu has
one entry, "Empty".

- **List**, titled with the room: Change Rooms, Custom Buttons, Lighting,
  Comfort, Security, Settings. Only those with something in them. Watch and
  Listen are not in it. Shades comes after Lighting.
- **Change Rooms:** floors, then the rooms of a floor. The current room is
  marked. A room whose `IS_ROOM_HIDDEN_V2` is 1 is left out.
- **Change Rooms on an SR-260:** the first line of List is the room's name, and
  List opens with the second line selected. List is always menu 0001; the remote
  draws arrows on both sides of the first line there. On the first line, Right
  (`c4.ln.is <menu> 0000 0000`) goes to the next room in the project's order and
  Left (`c4.ln.lb <menu> 0000`) to the one before, past hidden rooms and around
  the end. The remote gets "Loading Room...", the room line and the new List with
  its first line selected. Select (`c4.ln.is <menu> 0000 0001`) opens Change Rooms.
- **Custom Buttons:** the agent's menus for the project, then for the room, then
  their buttons by position. `GET_ROOM_SCREENS` with `ROOM_ID` on the agent, then
  `PRESS_BUTTON` and `RELEASE_BUTTON` with `ID`.
- **Lighting:** the room's lights with an on or off symbol. Choosing one sends
  `CLICK_TOGGLE_BUTTON`. There is no page for a level. Pressing 1 to 9 sends
  `SET_BRIGHTNESS_TARGET` with `PERCENT` 10 to 90 to the highlighted light, and
  nothing to the room. 0 sends `CLICK_TOGGLE_BUTTON`.
- **Comfort:** thermostats open a menu. Experience buttons show their state
  (`GetState`, `icon_description`) and act.
- **Thermostat:** Current Temp, Heat Setpoint, Cool Setpoint, Mode, Hold, Fan and
  Preset, each only if the thermostat's `GET_SETUP` and mode have it. A setpoint
  opens its value, "Raise Setpoint +1" and "Lower Setpoint -1". Mode, Hold and
  Fan open their choices with the current one marked. A thermostat behind a cloud
  service can take 3 to 10 seconds to report a new setpoint (seen on a Control4
  controller, 2026-12-31). Control4's own remote counts each press from the last
  reported value, so quick presses are lost there. Extend Remote shows and counts
  from the setpoint it asked for, for up to 15 seconds after the last press.
- **Security:** Locks & Sensors and the experience buttons, in the room's order.
  An enabled alarm partition in the room's list is not shown.
- **Settings:** Help, Config and About. On an SR-250, Config is the remote's own
  page (`c4.ln.sc 0e 0 0 0 ""`). Its Factory Defaults does nothing with Control4's
  driver either: Ok sends no message, and the remote refuses `c4.zr.frs` with
  `e00`. About shows the Director version, the firmware
  version and the MAC address.
- **Config on an SR-260:** pages whose values are read from the remote with
  `0g<seq> <message>` and set with `0s<seq> <message> <value>`. After a choice the
  value is read again and the page is sent again.
  - Display Brightness and Keypad Brightness: `c4.ln.slc 04 00 "<title>"` and
    `04 01`. The remote sends `c4.ln.cc` while it moves and `c4.ln.cs` at the end.
  - Motion Detect, `c4.zr.wom`: Off 00, Low 03, Medium 02, High 01.
  - Light Sensor, `c4.zr.ls`: On 01, Off 00.
  - Text Color, `c4.zr.tc`: six groups. Purple: 66, 8b, d3. Orange: fc, 8c, f0,
    f9. Blue: 02, 03, 7b. Green: 10, 1c, 9e. Red: 80, e0, ed. Grey: 6d, 92, bb.
  - Battery Level, `c4.zr.bl`: percent, shown with
    `c4.ln.sc 64 00 64 <percent> "Battery Level"`.
  - Recharge Station, `c4.zr.bt`: No 00. Yes is 01, not seen.
  - Factory Defaults: a menu with Cancel and Ok. Ok sends `0i<seq> c4.zr.frs`, and
    both go back to Config with Factory Defaults selected. About 3 s later the
    remote starts again. It stays joined and in its room.
- **Watch:** sources. One with its own menu has the arrow symbol.
- **Shades:** the names, each with the arrow symbol and without a state.
  - A shade with levels shows "Position: 28%" as text, then Toggle, Open and
    Close. Open is left out when it is fully open, and Close when it is closed.
    While it moves the menu is "Position: ->100%" and Stop. The menu is sent again
    when it starts and when it stops. The same line stays selected, also after the
    shorter menu. At first the line below the position is selected.
  - One without levels and without a stop shows Toggle, Open and Close.
  - Toggle sends `TOGGLE`, Stop sends `STOP`, and Open and Close send
    `SET_LEVEL_TARGET`. Extend Remote sends `UP` and `DOWN`, which do the same and
    also work without levels. Number keys do nothing.
- **Listen:** Now Playing, Share and the sources, such as Stations, in the room's
  order. Settings, with the arrow symbol, is the last line (SR-260). What it opens
  is not seen, so Extend Remote leaves it out.
- **A music service:** the menus its driver declares. Its layout is in
  `C4:GetDeviceData(id, "capabilities")`. Commands take `ARGS`, `LOCALE`,
  `NAVID`, `ROOMID` and `SEQ`, and the answer with the same `NAVID` and `SEQ`
  arrives as the system event `OnDataToUI`. A choice with several actions opens a
  menu of them. `<NextScreen>#nowplaying` opens Now Playing.
  - An item that isn't a link opens a menu of its actions, also when it has only
    one, as a station has "Select Station".
  - `NextScreen` `#home` closes the menu (`le`).
  - An account's settings open "Unsupported" with five lines: "This screen is
    not", "supported. Please use", "a touch panel or", "mobile device to",
    "access."
- **Share:** what plays now, each by a room that has it. Only one was playing
  when recorded. It opens Add Room, Remove Room, Mute and Off, each with the
  arrow symbol.
  - Add Room lists the other rooms by their ID, and sends `JOIN` with `JOIN_ID`
    and `ROOM_ID` to device 100002. Sent by a driver, that only returns the
    queue's number and adds no room (seen on a Control4 controller, 2026-12-31).
    `ADD_ROOMS_TO_SESSION` with a room of the session as `ROOM_ID` and the new
    room as `ROOM_ID_LIST` adds it, so Extend Remote sends that.
  - Remove Room lists the rooms that share, and sends `DESELECT_AUDIO_PATH` with
    `SOURCE_ID` and `SESSION_ID` to the room.
  - Each choice returns to the page above, with the same entry selected.
  - What Mute and Off open is not seen.
- **Now Playing:** what is playing, the queue and the service's actions, or
  Queue, Shuffle, Repeat and Clear for Control4's own player and when nothing
  plays.
  - What is playing opens a menu with its title, album and artist.
  - In Queue the one that plays has "♫ " (U+266B) in front. After an action of one
    of its songs, Queue is shown again.
  - Shuffle and Repeat have the symbol of the current choice when they are on.
    Variable 1003 of device 100002 has both for each room. `SHUFFLE` or `REPEAT`
    with only `ROOM_ID` turns it off. Control4's remote adds `szParamName` = 1 to
    turn it on, which the player ignores. Extend Remote sends `SHUFFLE` = 1 or
    `REPEAT` = 1, which works (Control4 controller, 2027-01-01).
  - Clear sends `REMOVE_QUEUE` with `ROOM_ID` and goes back to Listen.
  - Queue of Control4's own player is "Empty" when it has no songs. With songs it is
    not seen, so Extend Remote shows "Empty" then too.
