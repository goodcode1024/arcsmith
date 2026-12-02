#!/usr/bin/env python3
"""Pick an available iPad simulator UDID on a macOS runner."""

import json
import subprocess


def main() -> None:
    data = json.loads(
        subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
    )
    devices = []
    for runtime in sorted(data["devices"]):
        for device in data["devices"][runtime]:
            if device.get("isAvailable"):
                devices.append(device)

    for device in devices:
        if "iPad Pro 11-inch" in device.get("name", ""):
            print(device["udid"])
            return
    for device in devices:
        if device.get("name", "").startswith("iPad"):
            print(device["udid"])
            return
    raise SystemExit("No available iPad simulator found")


if __name__ == "__main__":
    main()
