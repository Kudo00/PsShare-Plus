# PShare Plus — implementation status

PShare Plus is a separate PS4 package identity based on the supplied PShare-PS4 source. The original PShare package is not overwritten.

## Current baseline

- Existing screenshot and saved-clip browsing is retained.
- Existing Discord webhook and other destination upload code is retained.
- The current PS4 build runs its watcher/uploader in a thread owned by the UI process. The UI destructor requests that thread to stop. Therefore this baseline does **not** upload after the app is closed.
- The existing source does not contain a live gameplay video capture pipeline. Uploading saved clips is not live streaming.
- `.github/workflows/ps4-build.yml` builds the PS4 package and runs host-side regression checks.

## Work still required for the requested features

### Independent background uploader

The uploader must become a separately loaded process/payload, with an explicit start/stop and health-check protocol. The current PS4 build only links `daemon/main.cpp` into the app and starts it as a thread. A standalone ELF build alone is not sufficient: the loader mechanism, process lifetime, filesystem permissions, networking initialization, and shutdown/restart behavior must all be verified on the target firmware before calling it a working background service.

### Live gameplay stream

A live stream requires access to a live encoded video source, an encoder or supported capture interface, and a transport to an RTMP/WebRTC relay. The current screenshot/clip filesystem watcher cannot provide this. The PBS-Payload project documents PS4 streaming support but lists hardware validation on firmware 6.72, 11.00 and 14.00; firmware 13.52 is not among its validated versions. Its kernel payload must not be treated as compatible with 13.52 without a matching validation.

### Discord stream announcement

Once a relay produces a reachable viewer URL, the existing Discord webhook destination code can post that URL. The relay itself must be hosted by the user or a selected streaming provider; the PS4 should not expose an unauthenticated viewer port directly to the public internet.

## Firmware safety

Target reported by the user: PS4 firmware 13.52, GoldHEN v2.4b18.12. The build workflow only creates the native app package; it does not install or execute a kernel payload and does not claim firmware-specific runtime validation.

## Build

Run the **PS4 package build** GitHub Actions workflow. It verifies the OpenOrbis 0.5.4 toolchain archive checksum, runs host tests, and uploads the generated `.pkg` as an Actions artifact.
