# Xbox Accessories — Official Documentation Dossier for PadCheck

Date: 2026-12-25. Directive (Justin, 2026-12-25): "find official xbox
accessories documentation, and begin full feature implementation".
This file is the research half only. No implementation is claimed here.

Target device / host (given context, not re-derived from official docs):
Xbox Series X|S Wireless Controller, VID:PID 045E:0B22, over Bluetooth,
PadCheck 0.1.1, native Objective-C, macOS 10.15 Catalina. On Catalina
GameController returns the device with profile = none, so HID-direct
(IOKit HID) is the working route.

## Authority rule

Authority below is official sources only: support.xbox.com, xbox.com,
news.xbox.com, learn.microsoft.com, developer.apple.com,
support.apple.com. Every feature row cites an exact official URL.

**Critical limit — no official wire protocol.** In the official sources
searched, Microsoft does **not** publish the Xbox controller wire
protocol: no GIP (Game Input Protocol) specification, no Bluetooth HID
report descriptor / report-ID / byte-layout specification, no rumble
output-report format, no battery-report format, and no firmware-update
protocol for this controller. Microsoft Learn documents host APIs that
abstract the wire away (GameInput, Windows.Gaming.Input); Xbox Support
documents user-facing behaviour. Therefore:

- Anything PadCheck learns from the device's own HID report descriptor,
  from observed input reports, or from observed output/feature reports
  is **OBSERVED**, not officially documented. It must be labelled
  observed in code, UI, and release notes, and re-verified per firmware.
- Do not cite Microsoft as the source for a byte offset, report ID,
  usage, or rumble encoding. Cite the descriptor dump / capture instead.
- The Windows registry mapping page (below) is a Windows driver-mapping
  mechanism for third-party controllers. It is not a wire spec for the
  Xbox controller and does not transfer to macOS.

## Protocol surfaces (vocabulary used in the matrix)

| Surface | What it is | Officially documented? |
|---|---|---|
| Bluetooth HID | Controller paired as a Bluetooth (LE) HID gamepad; host reads HID input reports, may write HID output reports | Pairing/behaviour yes; report format **no — observed only** |
| Xbox Wireless / GIP | Proprietary console / Wireless Adapter link; Dynamic Latency Input lives here | Behaviour named; protocol **not published** |
| USB-C wired | Wired play / charge; on console/Windows this is the Accessories-app and firmware route | Behaviour yes; wire format **not published** |
| GameController (Apple) | macOS abstraction: GCController + profiles (extended gamepad, Xbox gamepad, battery, haptics, light) | Yes, developer.apple.com; availability is version-gated |
| Xbox Accessories app | Microsoft configuration app on Xbox console and Windows 10/11 only | Yes; most features explicitly not over Bluetooth |
| GameInput / Windows.Gaming.Input | Microsoft host APIs on Windows/Xbox | Yes; no macOS equivalent, no wire format |

## Headline feasibility conclusions (Catalina, Bluetooth, HID-direct)

1. **Input reading is implementable.** Buttons, sticks, triggers, D-pad
   are officially documented controls; reading them on Catalina means
   parsing the observed Bluetooth HID descriptor/reports via IOKit HID,
   because the Catalina GameController profile for this controller is
   none (given context). Label the mapping observed.
2. **Share and Xbox buttons: documented controls, gated function.**
   Microsoft documents Share capture on Windows 11 and console only,
   explicitly not Windows 10, and Share remapping on console only.
   Whether the bits even appear in the Bluetooth HID report on Catalina
   is an observed-descriptor question. PadCheck may display a press if
   observed; it must not promise OS capture/share integration.
3. **Rumble / impulse triggers: documented hardware, undocumented
   encoding.** Four motors (2 body + 2 impulse-trigger) are officially
   documented for Xbox gamepads. No official Bluetooth HID output-report
   format is published. Any Catalina rumble is observed-encoding work:
   implementable only if the observed descriptor exposes an output
   report and bench captures confirm it; otherwise OS-/protocol-blocked.
   Apple's GCDeviceHaptics route is a macOS 11-era surface (see below),
   so it does not rescue Catalina.
4. **Battery: documented power source, undocumented telemetry.**
   AA (LR6) or rechargeable pack, up to 40 hours on AA per Microsoft's
   spec page. Battery *level* over Bluetooth HID / GCDeviceBattery is
   not documented by Microsoft for macOS; Apple's battery profile is
   macOS 11-era. On Catalina, level is observed-only if the descriptor
   exposes it; otherwise display "not reported", never an invented %.
5. **Firmware update, remapping profiles, calibration, LED/button
   colour, profile assignment: firmware-app-only.** Officially these
   live in the Xbox Accessories app on console / Windows 10/11, mostly
   requiring USB-C or Xbox Wireless Adapter, explicitly not Bluetooth,
   and there is no macOS Accessories app. PadCheck on Catalina must not
   attempt firmware update or persistent on-controller remap/calibration.
   It may offer *local* (in-app) remapping/dead-zones, labelled as
   PadCheck-local, not controller configuration.
6. **Headset jack: documented, transport-gated.** 3.5 mm stereo headset
   jack is official. Microsoft states the chat headset is not supported
   to a PC over Bluetooth; USB or Xbox Wireless Adapter is required.
   Expect no headset audio/mic over Bluetooth on Catalina; do not
   present the jack as a Catalina feature. (USB-C wired to Mac is a
   separate observed question; Microsoft's compatibility list does not
   include macOS at all — see below.)
7. **macOS is absent from Microsoft's compatibility list.** Microsoft
   lists Xbox Series X|S, Xbox One, Windows 10/11, Android, iOS.
   Apple, separately, documents pairing Xbox Wireless Controller
   Series X|S to Apple devices over Bluetooth and defers firmware
   updates to Microsoft's instructions. So Bluetooth pairing to a Mac
   is Apple-documented; feature parity on macOS is documented by
   neither vendor. Every PadCheck feature beyond pairing is therefore
   either Apple-API-gated or observed-HID work.
8. **GameController on Catalina is the wrong layer for this pad.**
   The extended-gamepad profile class is old (macOS 10.9+ per Apple's
   archive), but the modern Xbox-specific surface — Xbox gamepad
   profile, battery, haptics, light, remapping — is presented by Apple
   as macOS 11 / iOS 14-era (WWDC20, Supporting Game Controllers sample
   requires macOS 11.0+). Combined with profile = none observed on
   Catalina for 045E:0B22, full implementation on Catalina must be
   HID-direct, with GameController used, if at all, only as a
   presence/identity cross-check. Exact per-symbol availability must be
   confirmed against the Catalina SDK headers on the rig before any
   symbol is linked; this dossier does not certify a symbol as
   10.15-available unless a cited page says so.

## Feature matrix

Feasibility key: **Implementable** = can be built on Catalina over
Bluetooth HID (observed descriptor) or local app logic.
**OS-blocked** = Apple/Microsoft OS surface needed is not on Catalina /
not on macOS. **Firmware-app-only** = officially only via Xbox
Accessories app (console/Windows, USB/adapter) or console.
**Observed-only** = no official format; bench verification required.

| Feature | Official documentation (exact URL) | Protocol surface | Catalina feasibility |
|---|---|---|---|
| A / B / X / Y, View, Menu buttons | Gamepad overview lists D-pad; A, B, X, Y, View, Menu; sticks, bumpers, triggers: https://learn.microsoft.com/en-us/windows/uwp/gaming/gamepad-and-vibration ; parts/remap pointer: https://support.xbox.com/en-PH/help/hardware-network/controller/get-to-know-your-xbox-series-x-s-controller | Bluetooth HID input; GameController profile on newer macOS | **Implementable, observed mapping.** Read via IOKit HID descriptor/reports. |
| Left/right bumpers (LB/RB) | Same Gamepad overview: https://learn.microsoft.com/en-us/windows/uwp/gaming/gamepad-and-vibration ; textured bumpers: https://www.xbox.com/en-US/accessories/controllers/xbox-wireless-controller | Bluetooth HID input | **Implementable, observed mapping.** |
| Analog triggers LT/RT | "Each trigger provides an analog reading": https://learn.microsoft.com/en-us/windows/uwp/gaming/gamepad-and-vibration | Bluetooth HID input (analog axes) | **Implementable, observed mapping.** Range/dead-zone from observed reports; local dead-zone UI is PadCheck-local. |
| Thumbsticks + stick click | Gamepad overview: https://learn.microsoft.com/en-us/windows/uwp/gaming/gamepad-and-vibration ; XInput layout (2 sticks with digital button, 2 analog triggers, D-pad, 8 buttons): https://learn.microsoft.com/en-us/windows/win32/xinput/getting-started-with-xinput | Bluetooth HID input | **Implementable, observed mapping.** Centre/drift display and local dead-zone are app logic. Persistent recalibration is firmware-app-only (below). |
| Hybrid D-pad | https://www.xbox.com/en-US/accessories/controllers/xbox-wireless-controller and https://xboxdesignlab.xbox.com/controllers/xbox-wireless-controller | Bluetooth HID input (hat switch and/or buttons — observed) | **Implementable, observed mapping.** Diagonals depend on observed hat encoding. |
| Xbox button (power / guide) | Power on / hold 5–10 s to power-cycle: https://support.xbox.com/en-US/help/hardware-network/controller/wireless-controller-solution ; Apple pairing flow starts with Xbox button: https://support.apple.com/en-us/111101 | Controller-local + Bluetooth HID (bit presence observed) | **Partially implementable.** Display press only if observed in report. Guide/OS integration: **OS-blocked** (no macOS guide surface documented). Power behaviour is controller-local, not app-controlled. |
| Share button | Between View and Menu; clips/screenshots; Windows 11 + console only, **not Windows 10**; remap console only: https://support.xbox.com/en-PH/help/hardware-network/accessories/controller-share-button ; product page: https://www.xbox.com/en-IE/accessories/controllers/xbox-wireless-controller-usb-c | Bluetooth HID bit (observed); capture function is console/Windows 11 OS feature | **Display implementable if observed; capture/share OS-blocked; remap firmware-app/console-only.** Do not promise screenshot/clip capture on Catalina. |
| Pair / Connect button, Bluetooth pairing | Bluetooth setup: https://support.xbox.com/en-IS/help/hardware-network/accessories/connect-and-troubleshoot-xbox-one-bluetooth-issues ; Apple: hold Connect, select in Bluetooth settings: https://support.apple.com/en-us/111101 | Bluetooth HID pairing (OS Bluetooth stack) | **Implementable as guidance/status.** Pairing itself is macOS Bluetooth UI, not PadCheck. PadCheck can detect arrival via IOKit HID matching. |
| Multi-device memory / quick switch | "remembers multiple devices… switch between previously connected devices": https://news.xbox.com/en-us/2021/01/11/introducing-new-xbox-wireless-controller-pulse-red/amp/ ; pair/switch list: https://www.xbox.com/en-US/accessories/controllers/xbox-wireless-controller | Controller firmware + Bluetooth/Xbox Wireless | **Controller-local.** PadCheck can only observe connect/disconnect. No app control documented. |
| Bluetooth Low Energy | "implementing Bluetooth Low Energy (BTLE)": https://news.xbox.com/en-us/2020/03/16/xbox-series-x-controller/ | Bluetooth HID over LE | **Implementable** as transport assumption; still observed report format. |
| Xbox Wireless + Dynamic Latency Input | DLI delivers inputs more frequently to Series X\|S: https://news.xbox.com/en-us/2021/01/11/introducing-new-xbox-wireless-controller-pulse-red/amp/ ; connectivity spec: https://www.xbox.com/en-US/accessories/controllers/xbox-wireless-controller | Xbox Wireless / GIP (proprietary) | **OS-/protocol-blocked on Mac.** No Mac Xbox Wireless adapter path documented. Bluetooth latency is whatever HID gives; do not claim DLI. |
| USB-C wired play / play-and-charge | Included 9 ft USB-C cable, wired play; Windows 7/8.1 USB with some functionality unsupported: https://www.xbox.com/en-IE/accessories/controllers/xbox-wireless-controller-usb-c ; USB-C play & charge with rechargeable battery: https://news.xbox.com/en-us/2021/01/11/introducing-new-xbox-wireless-controller-pulse-red/amp/ | USB-C (GIP on console/Windows; Mac enumeration observed) | **Observed-only on Catalina.** Microsoft does not list macOS. If the pad enumerates as HID over USB on the rig, input reading may reuse the HID path; firmware/Accessories functions remain firmware-app-only. Verify on rig, label observed. |
| Body rumble (2 motors) + impulse triggers (2 motors) | Four motors; left rough/high-amplitude, right gentler; trigger motors sharp bursts = impulse triggers: https://learn.microsoft.com/en-us/windows/uwp/gaming/gamepad-and-vibration ; four 0.0–1.0 fields LeftMotor/RightMotor/LeftTrigger/RightTrigger: https://learn.microsoft.com/en-us/uwp/api/windows.gaming.input.gamepadvibration?view=winrt-28000 | Windows.Gaming.Input / GameInput on Microsoft platforms; Bluetooth HID output report **not officially specified**; Apple GCDeviceHaptics on macOS 11-era | **Observed-only / possibly blocked on Catalina.** Implement only behind a descriptor + bench-capture gate; ship disabled if unconfirmed. Never cite Microsoft for the encoding. |
| Vibration disable / motor adjustment | Controller vibration can be disabled (accessibility): https://support.xbox.com/en-MY/help/account-profile/accessibility/mobility-disabilities-accessibility-and-features ; Elite motor control adjusted in app (Elite, not standard pad): https://xboxdesignlab.xbox.com/controllers/elite-wireless-controller-series-2 | Console settings / Accessories app | **Firmware-app/console-only** as a persistent controller setting. PadCheck-local "do not send rumble" is app logic only. |
| Battery type: AA (LR6) or rechargeable pack | Two choices: AA (LR6), Play & Charge rechargeable pack: https://support.xbox.com/en-ZA/help/hardware-network/controller/using-batteries-in-xbox-wireless-controller ; AA up to 40 hours: https://xboxdesignlab.xbox.com/controllers/xbox-wireless-controller | Controller-local power | **Documented fact for UI copy.** No app control. |
| Battery level telemetry | No Microsoft macOS/Bluetooth level spec found in official sources searched. Apple GCDeviceBattery = "charge level and state", listed under GameController: https://developer.apple.com/documentation/gamecontroller/gcdevicehaptics (framework index listing GCDeviceBattery/GCDeviceLight) and WWDC20 battery-level feature: https://developer.apple.com/videos/play/wwdc2020/10614/ | GCDeviceBattery (macOS 11-era) or observed HID battery report | **OS-blocked via Apple API on Catalina; observed-only via HID.** Show level only if descriptor/report proves it; otherwise "not reported". |
| 3.5 mm stereo headset jack (audio + chat mic) | Plug in compatible headset, 3.5 mm jack: https://www.xbox.com/en-US/accessories/controllers/xbox-wireless-controller ; chat headset: PC requires USB or Xbox Wireless Adapter, **not supported via Bluetooth**: https://support.xbox.com/en-US/help/hardware-network/accessories/set-up-and-use-chat-headset | Analog jack; audio transport over USB / Xbox Wireless (GIP audio), not Bluetooth HID | **OS-/transport-blocked over Bluetooth on Catalina.** Do not list headset audio/mic as a PadCheck Bluetooth feature. USB-to-Mac audio is undocumented by Microsoft; observed-only if ever tested. |
| Button remapping / profiles (persistent, on-controller) | Button mapping via Xbox Accessories app for Series X\|S, One, Windows 10/11; Windows app requires USB-C cable: https://www.xbox.com/en-IE/accessories/controllers/xbox-wireless-controller-usb-c ; app customisation/profiles: https://support.xbox.com/en-PH/help/hardware-network/accessories/xbox-accessories-app | Accessories app (console/Windows, USB/adapter; most features not Bluetooth) | **Firmware-app-only.** PadCheck-local remapping for its own display/test is implementable but must be labelled local, not controller configuration. |
| Share-button remapping | Console only: https://support.xbox.com/en-PH/help/hardware-network/accessories/controller-share-button | Console / Accessories app | **Firmware-app/console-only.** |
| Keyboard/mouse mapping of sticks/buttons | Elite Series 2 + Adaptive Controller only in cited release notes: https://support.xbox.com/en-MK/help/hardware-network/xbox-insider-release-notes/console/omega/2024/11/omega-2411-241107-2000 | Accessories app | **Not a standard-pad feature** per cited official note; do not implement/claim for 0B22. |
| Firmware update | Update wirelessly (console), USB, or PC Xbox Accessories app: https://support.xbox.com/en-PH/help/hardware-network/controller/update-xbox-wireless-controller ; Apple defers to Microsoft instructions: https://support.apple.com/en-us/111101 | Accessories app / console; not Bluetooth-to-PC app route | **Firmware-app-only. Do not attempt from PadCheck.** UI may link/instruct: update on console or Windows PC via USB. |
| Firmware reversion (Bluetooth regression) | Revert via console Accessories app flow if post-update Bluetooth issues on non-Xbox devices: https://support.xbox.com/en-MY/help/hardware-network/accessories/controller-firmware-reversion | Console Accessories app | **Firmware-app/console-only.** Relevant support copy for Catalina Bluetooth dropouts; not app-implementable. |
| Stick / trigger recalibration | Self-calibration tool in Xbox Accessories app, Wireless Controller + Elite Series 2: https://support.xbox.com/en-IE/help/hardware-network/controller/controller-calibration-tool | Accessories app | **Firmware-app-only** (persistent). PadCheck may *measure* drift/trigger range locally; label measurement, not calibration. |
| Xbox button LED / colour | Accessories app features incl. "XBOX button colour and profile configuration" only on Series X\|S, One, Windows 10/11 (edition footnote): https://www.xbox.com/en-ie/accessories/controllers/xbox-wireless-controller-team-spirit-limited-edition-with-xbox-design-lab ; Apple GCDeviceLight = coloured light on device: https://developer.apple.com/documentation/gamecontroller/gcdevicehaptics | Accessories app; GCDeviceLight (macOS 11-era) | **Firmware-app-only / OS-blocked on Catalina.** No LED control from PadCheck. Pairing/power LED behaviour is controller-local; no official LED pattern spec was found in sources searched — do not invent blink codes. |
| Assign to profile / sign-in with controller | More options: updating + assigning to Xbox profile: https://support.xbox.com/en-PH/help/hardware-network/accessories/xbox-accessories-app | Console / Accessories app | **Firmware-app/console-only.** Irrelevant on Mac; exclude. |
| Platform compatibility (official list) | Series X\|S, Xbox One, Windows 10/11, Android, iOS; select devices/OS versions, some functionality not supported: https://www.xbox.com/en-US/accessories/controllers/xbox-wireless-controller ; per-OS differences table (table content not in text fetch): https://support.xbox.com/en-MY/help/hardware-network/accessories/xbox-controller-functionality-operating-systems | — | **macOS not listed by Microsoft.** Apple lists Series X\|S controllers for Apple-device Bluetooth pairing: https://support.apple.com/en-us/111101 . PadCheck is therefore an observed-HID utility on an Apple-paired device, not a Microsoft-supported Mac configuration. Say so in README. |
| Security-update horizon | Xbox Wireless Controller released Nov 2020, security updates through Dec 2025: https://support.xbox.com/en-MY/help/hardware-network/warranty-service/Xbox-security-update-disclosure | Firmware | Context only: as of 2026-12-25 that horizon has passed per cited page. No PadCheck action; do not promise future firmware fixes. |

## Microsoft host APIs — what they do and do not give PadCheck

- **GameInput**: next-generation unified input API; superset of XInput,
  DirectInput, Raw Input, HID, WinRT; haptics/sensors/force feedback;
  Xbox via GDK, PC via NuGet, Windows 10 19H1+. Source:
  https://learn.microsoft.com/pl-pl/gaming/gdk/_content/gc/input/overviews/input-overview
  (locale URL as returned by search; content is Microsoft Learn).
  No macOS version is documented. Useful as the official *semantic*
  model (kinds, rumble params), not as code or wire format for Catalina.
- **Windows.Gaming.Input Gamepad**: fixed gamepad semantics + four-motor
  vibration (above). **RawGameController**: generic unnamed
  buttons/switches/axes arrays, polling via GetCurrentReading,
  HardwareVendorId/HardwareProductId matching, GetButtonLabel. Source:
  https://learn.microsoft.com/en-us/windows/uwp/gaming/raw-game-controller
  This is the closest official analogue to PadCheck's HID-direct model:
  generic arrays + VID/PID identity. It still publishes no report bytes.
- **Input for games** (namespace overview):
  https://learn.microsoft.com/en-us/windows/uwp/gaming/input-for-games
- **Registry data for game controllers**: Windows-only VID/PID/usage
  mapping so third-party pads appear as Gamepad etc. Source:
  https://learn.microsoft.com/en-us/windows/uwp/gaming/registry-data-for-game-controllers
  Not applicable to macOS; do not port its mapping values as if they
  described the Xbox pad's HID descriptor.
- **XInput**: legacy, 2-motor rumble only, up to 4 controllers, headset
  audio IDs. Source:
  https://learn.microsoft.com/en-us/windows/win32/xinput/getting-started-with-xinput
  Confirms impulse triggers and Share are beyond XInput semantics.

## Apple surfaces — version gates that decide Catalina

- **GameController framework** (current docs): third-party controllers
  incl. Xbox; profile objects for buttons/triggers/sticks/D-pad;
  haptics engines; user remapping in Settings. Source:
  https://developer.apple.com/documentation/gamecontroller
  Current-docs behaviour must not be back-projected onto Catalina.
- **Supporting Game Controllers sample**: iOS 14.0+ / macOS 11.0+ /
  tvOS 14.0+, Xcode 12.5+. Source:
  https://developer.apple.com/documentation/gamecontroller/supporting-game-controllers
  This is the modern profile/haptics/lighting/motion surface. Catalina
  (10.15) is below it.
- **WWDC20 Advancements in Game Controllers**: Elite Series 2 + Adaptive
  support, Core Haptics rumble, custom mapping, motion, lights, battery
  level. Source: https://developer.apple.com/videos/play/wwdc2020/10614/
  WWDC20 corresponds to the macOS 11 / iOS 14 generation. Treat
  GCXboxGamepad, GCDeviceBattery, GCDeviceHaptics, GCDeviceLight as
  **not Catalina surfaces** unless Catalina SDK headers on the rig prove
  a specific symbol — and even then, profile = none for this pad on
  Catalina (given context) blocks the profile route.
- **Extended gamepad (legacy)**: GCSupportedGameControllers /
  ExtendedGamepad documented for macOS 10.9+ in Apple's archive.
  Source: https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CocoaKeys.html
  Existence of the class on Catalina does not give this controller a
  profile; observed profile = none governs.
- **GCDeviceHaptics**: create engine with locality, supportedLocalities.
  Source: https://developer.apple.com/documentation/gamecontroller/gcdevicehaptics
  Same page's framework index lists GCDeviceBattery and GCDeviceLight.
- **Apple Support pairing**: Series S / Series X controllers listed;
  Xbox button on, hold Connect, select in Bluetooth settings; firmware
  update deferred to Microsoft. Source:
  https://support.apple.com/en-us/111101
- **Button customisation in Settings**: documented for macOS Ventura
  13+ in the general wireless-controller article. Source:
  https://support.apple.com/en-ca/111099
  No Catalina equivalent is documented there. PadCheck-local remap only.
- **IOKit HID (the Catalina route)**: IOKit includes a HID family for
  mice/keyboards/joysticks (archive architectural overview):
  https://developer.apple.com/library/archive/documentation/DeviceDrivers/Conceptual/IOKitFundamentals/ArchitectOverview/ArchitectOverview.html
  HID report/element model and usb.org HID spec pointer:
  https://developer.apple.com/documentation/hiddriverkit/handling-keyboard-events-from-a-human-interface-device
  (DriverKit page; the underlying HID concepts are the standard ones.
  User-space IOHIDManager/IOHIDDevice is the Catalina app route —
  confirm exact symbols against the 10.15 SDK on the rig.)
- **Sandbox**: USB device interaction incl. HID joysticks is the
  com.apple.security.device.usb entitlement in Apple's archive:
  https://developer.apple.com/library/archive/documentation/Miscellaneous/Reference/EntitlementKeyReference/Chapters/EnablingAppSandbox.html
  If PadCheck ships sandboxed, this entitlement and Bluetooth/HID
  access must be tested on Catalina; unsandboxed local builds avoid
  the question. Do not assume.
- **Kernel extensions**: IOHIDFamily KPIs deprecated in Catalina,
  unsupported in Big Sur; HIDDriverKit is the successor. Source:
  https://developer.apple.com/support/kernel-extensions/
  PadCheck needs no kext and must not build one for Catalina.

## Implementation order implied by the official record

1. HID-direct input (observed descriptor): all buttons incl. View/Menu,
   sticks, triggers, D-pad; Share/Xbox bits displayed only if observed.
2. Local diagnostics: drift, trigger range, button test, connect/
   disconnect, VID/PID identity. Labelled measurement, not calibration.
3. Battery display only if observed report proves it; else explicit
   "not reported over Bluetooth on Catalina".
4. Rumble/impulse only behind descriptor + bench gate; default off;
   encoding labelled observed, per-firmware re-verification.
5. Local remap/dead-zones labelled PadCheck-local.
6. Explicit non-features in UI/README, with official reason: firmware
   update, persistent remap/profiles, calibration, LED colour, headset
   audio over Bluetooth, Share capture, DLI/Xbox Wireless. Each points
   to console/Windows Accessories app per Microsoft's own docs.

## Fetch limitations (honesty note)

Several support.xbox.com pages render tables/parts diagrams that the
text fetch did not return (e.g. per-OS functionality table, parts list).
Claims above rest only on text actually returned by search/open on
2026-12-25. Where a table was not returned, this dossier says so rather
than reconstructing it. Locale segments in URLs (en-PH, en-IS, etc.)
are as returned by search; the articles are the official Xbox Support
articles of those titles.

## Sources list (official only)

Xbox / Microsoft:
- https://support.xbox.com/en-PH/help/hardware-network/controller/get-to-know-your-xbox-series-x-s-controller
- https://support.xbox.com/en-PH/help/hardware-network/accessories/controller-share-button
- https://support.xbox.com/en-IS/help/hardware-network/accessories/connect-and-troubleshoot-xbox-one-bluetooth-issues
- https://support.xbox.com/en-MY/help/hardware-network/accessories/xbox-controller-functionality-operating-systems
- https://support.xbox.com/en-PH/help/hardware-network/accessories/xbox-accessories-app
- https://support.xbox.com/en-PH/help/hardware-network/controller/update-xbox-wireless-controller
- https://support.xbox.com/en-ZA/help/hardware-network/controller/using-batteries-in-xbox-wireless-controller
- https://support.xbox.com/en-US/help/hardware-network/accessories/set-up-and-use-chat-headset
- https://support.xbox.com/en-IE/help/hardware-network/controller/controller-calibration-tool
- https://support.xbox.com/en-MY/help/hardware-network/accessories/controller-firmware-reversion
- https://support.xbox.com/en-HK/help/hardware-network/controller/connect-a-wireless-controller
- https://support.xbox.com/en-US/help/hardware-network/controller/wireless-controller-solution
- https://support.xbox.com/en-MY/help/account-profile/accessibility/mobility-disabilities-accessibility-and-features
- https://support.xbox.com/en-MY/help/hardware-network/warranty-service/Xbox-security-update-disclosure
- https://support.xbox.com/en-MK/help/hardware-network/xbox-insider-release-notes/console/omega/2024/11/omega-2411-241107-2000
- https://www.xbox.com/en-US/accessories/controllers/xbox-wireless-controller
- https://www.xbox.com/en-IE/accessories/controllers/xbox-wireless-controller-usb-c
- https://www.xbox.com/en-ie/accessories/controllers/xbox-wireless-controller-team-spirit-limited-edition-with-xbox-design-lab
- https://xboxdesignlab.xbox.com/controllers/xbox-wireless-controller
- https://xboxdesignlab.xbox.com/controllers/elite-wireless-controller-series-2
- https://news.xbox.com/en-us/2020/03/16/xbox-series-x-controller/
- https://news.xbox.com/en-us/2021/01/11/introducing-new-xbox-wireless-controller-pulse-red/amp/
- https://learn.microsoft.com/pl-pl/gaming/gdk/_content/gc/input/overviews/input-overview
- https://learn.microsoft.com/en-us/windows/uwp/gaming/gamepad-and-vibration
- https://learn.microsoft.com/en-us/windows/uwp/gaming/raw-game-controller
- https://learn.microsoft.com/en-us/windows/uwp/gaming/input-for-games
- https://learn.microsoft.com/en-us/windows/uwp/gaming/registry-data-for-game-controllers
- https://learn.microsoft.com/en-us/uwp/api/windows.gaming.input.gamepadvibration?view=winrt-28000
- https://learn.microsoft.com/en-us/windows/win32/xinput/getting-started-with-xinput

Apple:
- https://developer.apple.com/documentation/gamecontroller
- https://developer.apple.com/documentation/gamecontroller/supporting-game-controllers
- https://developer.apple.com/documentation/gamecontroller/gcdevicehaptics
- https://developer.apple.com/videos/play/wwdc2020/10614/
- https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CocoaKeys.html
- https://developer.apple.com/library/archive/documentation/DeviceDrivers/Conceptual/IOKitFundamentals/ArchitectOverview/ArchitectOverview.html
- https://developer.apple.com/documentation/hiddriverkit/handling-keyboard-events-from-a-human-interface-device
- https://developer.apple.com/library/archive/documentation/Miscellaneous/Reference/EntitlementKeyReference/Chapters/EnablingAppSandbox.html
- https://developer.apple.com/support/kernel-extensions/
- https://support.apple.com/en-us/111101
- https://support.apple.com/en-ca/111099
