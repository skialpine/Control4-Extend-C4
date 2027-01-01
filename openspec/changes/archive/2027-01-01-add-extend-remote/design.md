# Design

## Split

The link driver owns the radio: message numbering, answers, retries, text limits, menu numbers, and telling the remote to sleep once nothing more is coming. It keeps every menu that shows no state so they open without a round trip. The destination driver owns everything about the room: key commands, menu contents, states and choices.

## Menus

- Control4's own remote is the reference (`native-menus.md`).
- Kept menus are those that show no state, such as List, Watch, Listen, Change Rooms and Settings. They are sent to the link driver on connection and after each navigator refresh (`OnPIP`). The remote itself then gets only its room line and the time, as from Control4's driver.
- Pages with live state are requested when opened. The destination watches the page's variables, or an experience button's `OnDataToUI`, only while the page is open. The source ignores an unchanged page and sends an SR-250 only the entries that changed.
- A music service's menus follow the `<UI>` its driver declares. A page is named by the way to it from the service, so Back asks for the same screen again.
- An SR-260's symbols for a state are not known, so its text says the state.
- Choices are checked against the room's current list before they run.
- A lock or relay needs two choices.

## Limits

The alarm, weather, cameras and pools are left out, as on Control4's own remote. A music screen shows its first 250 entries. A service's settings show the same message as on Control4's remote. The queue of Control4's own player shows as empty, because how it lists songs is not recorded. Settings at the end of Listen is left out for the same reason. The red 4 button opens the remote's own menu, not the TV's.
