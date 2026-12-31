# Control4's own remote menus

What Control4's drivers send to an SR-250 (OS 4.3.0) and an SR-260 (OS 3.4.3),
read from Director's log on 2026-12-30. Extend Remote follows this, except where a
line says otherwise. Lines marked "not seen" still need a recording.

## When messages are sent

- **Remote starts:** "Initializing...", eleven symbols (`c4.ln.ci <slot> <6
  bytes>`), an empty notice, the language and the time.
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
| `\0`       |        | The current choice                         |
| `\1`       |        | A light that is on                         |
| `\2`       |        | A light that is off                        |
| `\5`       |        | Closed, under Locks & Sensors              |
| `\6`       |        | Open, under Locks & Sensors                |

## Menus

Back returns to the menu above with the same entry selected. An empty menu has
one entry, "Empty".

- **List**, titled with the room: Change Rooms, Custom Buttons, Lighting,
  Comfort, Security, Settings. Only those with something in them. Watch and
  Listen are not in it. The place of Shades is not seen.
- **Change Rooms:** floors, then the rooms of a floor. The current room is
  marked. A room whose `IS_ROOM_HIDDEN_V2` is 1 is left out.
- **Custom Buttons:** the agent's menus for the project, then for the room, then
  their buttons by position. `GET_ROOM_SCREENS` with `ROOM_ID` on the agent, then
  `PRESS_BUTTON` and `RELEASE_BUTTON` with `ID`.
- **Lighting:** the room's lights with an on or off symbol. Choosing one sends
  `CLICK_TOGGLE_BUTTON`. There is no page for a level.
- **Comfort:** thermostats open a menu. Experience buttons show their state
  (`GetState`, `icon_description`) and act.
- **Thermostat:** Current Temp, Heat Setpoint, Cool Setpoint, Mode, Hold, Fan and
  Preset, each only if the thermostat's `GET_SETUP` and mode have it. A setpoint
  opens its value, "Raise Setpoint +1" and "Lower Setpoint -1". Mode, Hold and
  Fan open their choices with the current one marked.
- **Security:** Locks & Sensors and the experience buttons, in the room's order.
  An enabled alarm partition in the room's list is not shown.
- **Settings:** Help, Config and About. Config is the remote's own page
  (`c4.ln.sc 0e 0 0 0 ""`). About shows the Director version, the firmware
  version and the MAC address.
- **Watch:** sources. One with its own menu has the arrow symbol.
- **Listen:** Now Playing, Share and the sources, such as Stations, in the room's
  order.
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
    and `ROOM_ID` to device 100002.
  - Remove Room lists the rooms that share, and sends `DESELECT_AUDIO_PATH` with
    `SOURCE_ID` and `SESSION_ID` to the room.
  - Each choice returns to the page above, with the same entry selected.
  - What Mute and Off open is not seen.
- **Now Playing:** what is playing, the queue and the service's actions, or
  Queue, Shuffle, Repeat and Clear for Control4's own player and when nothing
  plays. What those four send is not seen, so Extend Remote shows "Empty" there.
