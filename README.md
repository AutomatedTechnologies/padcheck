# PadCheck 0.1.1

Xbox controller test bench for macOS, by Detroit Automation Academy.
Native Objective-C (AppKit + GameController), x86_64, macOS 10.15+,
ad-hoc signed, not notarized — right-click Open on first launch.

Detects controllers over Bluetooth/USB through Apple's GameController
framework (Xbox-family pads are picked first; any other pad is shown
and labelled non-Xbox; on Catalina, where GameController can report
an Xbox pad as vendor "Unknown", the HID vendor ID (Microsoft
0x045E) identifies it, and the raw identity fields are shown in
the window), and visualizes live input: both thumbsticks,
triggers as analog bars, ABXY, bumpers, D-pad, Menu/View, stick
clicks, plus a text summary line. Battery level and charging state
are shown where the OS exposes them (macOS 11+); on Catalina the
detail line reads "battery n/a" rather than inventing a number.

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
