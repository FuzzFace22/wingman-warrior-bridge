# wingman-warrior-bridge
Native macOS app that reads a Logitech WingMan Warrior over a USB-to-RS-232 serial adapter and exposes it as a virtual HID joystick for MAME.

## Status

The first implementation includes the SWIFT serial handshake and packet decoder, a virtual HID game-controller report, Intel/Apple Silicon packaging, and an optional compact test panel. It is not yet validated against the physical Warrior or PL2303GT adapter; macOS build and hardware testing are required before relying on it in MAME.

## Protocol and hardware

The decoder follows the Linux `warrior` driver and `inputattach --warrior` setup:

- Serial setup starts at 1200 baud, 7 data bits, 2 stop bits; the app sends `*S` and requires its byte-for-byte echo.
- After initialization it switches to 4800 baud, 8 data bits, 1 stop bit.
- It translates joystick X/Y, throttle, hat, four reported buttons, and the relative spinner into a virtual HID joystick report.

The source reference is [Linux `warrior.c`](https://github.com/OpenELEC/linux/blob/master/drivers/input/joystick/warrior.c) and [inputattach](https://github.com/linuxwacom/input-wacom/blob/master/inputattach/inputattach.c). Per-game control mapping is intentionally left to MAME; this app handles serial/HID translation and live input verification.

Use an RS-232 serial adapter, not a passive DB9-to-gameport wiring adapter. The app does not supply power to the joystick. Verify that the adapter and cable provide the electrical interface and power arrangement required by the Warrior; do not connect unknown voltages to the joystick. macOS must recognize the PL2303GT adapter and expose a `/dev/cu.*` serial device.

## Build and test on macOS

Requires macOS 13 or later and Swift 5.9 or later. Building the app requires Xcode Command Line Tools; running `swift test` requires the full Xcode app because XCTest is not included with the standalone Command Line Tools.

```sh
swift test
swift run WingmanWarriorBridge
Scripts/package-app.sh
```

The packaging script builds arm64 and x86_64 executables and creates `dist/WingManWarriorBridge.app`. The test panel is a popover capped to at most half the display width and height (one-quarter of screen area).

## Use

1. Connect the adapter and select its `/dev/cu.*` port.
2. Connect in the app. A successful `*S` handshake creates a virtual HID joystick.
3. Use **Device → Show Test Panel** to check movement, throttle, hat, spinner, and each button.
4. Select the virtual joystick and configure per-game inputs in MAME.

This project is distributed under GPL-2.0-or-later (see `LICENSE`). Its protocol decoder derives from the Linux Warrior driver by Vojtech Pavlik; see the linked source for upstream attribution.
