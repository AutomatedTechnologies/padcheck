# PadCheck 0.2.0

Xbox controller test bench for macOS, by Detroit Automation Academy.
Native Objective-C (AppKit + GameController), x86_64, macOS 10.15+,
ad-hoc signed, not notarized — right-click Open on first launch.

Detects Xbox controllers (Microsoft VID 0x045E) and reads them
directly over IOKit HID — on Catalina GameController gives this pad
no extended profile, so live input comes from HID reports
(observed Bluetooth report format; Microsoft does not publish the
wire format — see docs/xbox-accessories-official.md). Live input:
both thumbsticks with deadzone, analog triggers, ABXY, bumpers,
D-pad, Menu/View/Share/Xbox buttons, stick clicks, raw report
readout. Rumble test buttons drive all four motors (grip +
impulse triggers) via HID output report, fail-closed with the
refusal stated. Battery level comes from the HID battery report
when the pad sends one, otherwise "battery n/a" — never invented.
Device panel shows VID/PID, product, manufacturer, transport,
version, serial as reported. Multiple pads: Next pad cycles.
GameController remains the fallback path for non-Xbox pads.
Firmware update, button remapping, and profiles are Xbox
Accessories app features (official) and are not available on
macOS; PadCheck states that instead of faking them.

Pairing is the operating system's job: Bluetooth settings or a USB
cable. Which Xbox controller models pair depends on the macOS
version; PadCheck reports what GameController sees.

Xbox is a trademark of Microsoft. PadCheck is not affiliated with
or endorsed by Microsoft; compatibility is stated nominatively.
No Microsoft assets are included.

Build: `sh build.sh` (harness + package/identity gate). The shipped
Mach-O is built by estate CI on macOS; source is included in the
download under `source/`.

License: Academy License (revocable), see LICENSE-ACADEMY.txt.
Status: testing.
