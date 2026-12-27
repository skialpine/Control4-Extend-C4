# Spec Delta

## Purpose

Preserve native lighting and physical button behavior across independent projects.

## ADDED Requirements

### Requirement: Physical paddle multi-tap
Both paddles on LDZ-101, LDZ-102 and LDZ-5S1 SHALL support single, double and triple taps, hold and release while retaining local operation.

#### Scenario: Unchanged load
- **WHEN** the user double taps the top paddle at full output or the bottom paddle while off
- **THEN** exactly one matching double tap fires and no single tap fires

### Requirement: Gesture origin
Physical keypad and paddle events SHALL remain distinct from commands, scene changes and load reports.

#### Scenario: Remote control
- **WHEN** a scene changes a paired dimmer
- **THEN** feedback updates without a physical tap

### Requirement: Keypad behavior
The bridge SHALL support standard first- and second-generation two-, three- and six-button keypads, and keypads of any brand that use Control4's keypad proxy. Each physical button SHALL expose the same Programming events as the original through the native keypad proxy: press, release and independent tap counts through three. It SHALL NOT add events the original lacks. Each button SHALL also expose button links and available LED feedback.

#### Scenario: Match the physical keypad
- **WHEN** an installer extends a keypad
- **THEN** the client offers exactly the original button count and preserves the identity of each button even when event or link IDs skip positions

#### Scenario: Keypad with buttons chosen by its installer
- **WHEN** the original uses the keypad proxy
- **THEN** its copy has the same buttons, with their places, sizes and names, and starts with their colors
- **AND** an earlier Connector is not offered it

#### Scenario: Buttons changed at the original
- **WHEN** a button of the original is renamed, added, removed or resized and the device list is refreshed
- **THEN** the copy takes the same change, and the other buttons keep their Programming and links

#### Scenario: Light a linked button
- **WHEN** a copied button is linked to a light that reports its state
- **THEN** the original button's light follows it, using the linked light's colors or the installer's chosen colors per button

#### Scenario: Return a borrowed light
- **WHEN** the link or the copy is removed, or the connection stays down
- **THEN** the original button's saved colors and Follow Bound Color return

#### Scenario: Hold a linked button
- **WHEN** the user holds then releases a dimming button
- **THEN** dimming stops on release and no tap fires

### Requirement: Native controls
Dimmers SHALL support level, ramp, stop and scenes. Binary loads SHALL offer switching without brightness.

#### Scenario: Recall a mixed scene
- **WHEN** a scene applies a dim level and switches a binary light off
- **THEN** both native controls reflect confirmed results

### Requirement: Linked button lights
A dimmer or switch whose copy controls another light SHALL show that light's state on the linked button, in the original's own colors.

#### Scenario: Original's load stays on
- **WHEN** the copy's top or bottom is linked to a light that turns on or off
- **THEN** that button on the original shows its own on or off color to match, whatever the original's load does

#### Scenario: Return the lights
- **WHEN** the link or the copy is removed, or the connection stays down
- **THEN** the original button follows its own load again with its own colors

### Requirement: Shared on level
The receiving project SHALL own the on level of an extended dimmer. The original SHALL use that level for a press on its own paddle.

#### Scenario: First connection
- **WHEN** an extended dimmer still has the default on level and the original has another
- **THEN** the extended dimmer takes the original's level and the original is unchanged

#### Scenario: Change the on level
- **WHEN** the installer changes the on level in the receiving project, connected or not
- **THEN** the original has the same level as soon as the projects are connected

#### Scenario: Change made at the original
- **WHEN** the on level is changed in the original project
- **THEN** the next connection restores the receiving project's level

### Requirement: Independent paddle LED settings
Supported lights SHALL expose top and bottom on and off colors independently in setup and Programming. LED attachment SHALL change only by explicit choice.

#### Scenario: Change a color
- **WHEN** the installer changes the top on color
- **THEN** the other three colors, LED attachment, button attachment, load and Programming stay unchanged
- **AND** confirmation requires a matching source observation

#### Scenario: Attachment is unknown
- **WHEN** the source reports colors without an attachment state
- **THEN** the destination preserves the unknown state and sends no attachment command during a color edit

### Requirement: Distinct targets with matching names
Migration preview SHALL resolve each saved action by identity and wiring. It SHALL flag unresolved outlet targets for explicit repair and preserve valid actions.

#### Scenario: One of two matching lights has no outlet
- **WHEN** two actions name the same light and only one target has an outlet binding
- **THEN** the preview identifies the unbound action and shows the connected candidate
- **AND** browsing does not combine actions, change Programming or choose a replacement

### Requirement: Lights of any brand
The bridge SHALL share a light of any brand that uses Control4's light proxy and reports its state. It SHALL offer dimming, colors and a white range only as the original has them, and button events only for the LDZ-101, LDZ-102 and LDZ-5S1.

#### Scenario: Change the color from either project
- **WHEN** the color changes at the original or at its copy
- **THEN** both show the color the original reports

#### Scenario: Status after a command
- **WHEN** a copy sends a command and the original later changes by itself
- **THEN** the copy shows the later change

### Requirement: Blinds and fans of any brand
The bridge SHALL share a blind or a fan with one to seven speeds of any brand. A copy SHALL show the state the original reports and SHALL offer only what the original can do.

#### Scenario: Blind without levels
- **WHEN** the original has no level
- **THEN** its copy offers open and close, and a stop only if the original has one

#### Scenario: Fan that reverses
- **WHEN** the original says it can reverse
- **THEN** Quick Setup adds a fan with a direction control, and either project can change the direction
- **AND** a copy added earlier without that control keeps its original

#### Scenario: Fan turned on without a speed
- **WHEN** the destination turns a fan on
- **THEN** the original chooses the speed, unless the installer chose to start at the preset speed

#### Scenario: Link lost
- **WHEN** the link closes
- **THEN** a fan shows offline, a blind keeps its last position, and neither sends a request until the original's state is known again
