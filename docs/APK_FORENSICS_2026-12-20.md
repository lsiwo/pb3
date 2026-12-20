# PB3 APK forensic findings — 2026-12-20

## Input and reproducibility

- Input artifact: `Payback3-Coastline-3.0.4-RU-local-test02.apk`
- SHA-256: `e1c94a32e4bfd6e95f4db5c11e3f8d4efc82be787aeb79b3d0a3b554adbd3f6b`
- Static analysis workflow: [run 50617824960](https://github.com/lsiwo/pb3/actions/runs/50617824960), completed successfully.
- This is static inspection only. No Android device/emulator launch test or crash reproduction has been performed.

## Confirmed package facts

- Package: `net.apex_designs.pb3`
- Version: `3.0.4` (versionCode 23)
- minSdk 29; targetSdk 36; compileSdk 37
- Native ABI: `arm64-v8a` only
- Launcher: `re.coast.Launch`
- Game activity: `net.apex_designs.pb3.PaybackActivity`
- Application class: `com.pairip.application.Application`
- Native game library: `lib/arm64-v8a/libpayback3.so`
- Required feature in manifest: Vulkan 1.1 (`android.hardware.vulkan.version=0x00401000`) and ASTC LDR texture compression.

## Network/offline finding

The merged manifest has **no** `android.permission.INTERNET`. It does include `ACCESS_NETWORK_STATE` and `ACCESS_WIFI_STATE`, which allow state inspection but not ordinary app network sockets. Therefore the current evidence does not support the claim that a live network request is the direct cause of this build's launch crash.

The manifest still contains:
- `com.android.vending.CHECK_LICENSE`
- `com.android.vending.BILLING`
- Google Play Billing Client 9.1.0 metadata and proxy billing activities
- Google Play / Play Store package and intent queries
- Google Mobile Ads and AppLovin SDK metadata and components
- AD_ID and Android Ad Services permissions

The embedded `assets/coast/notes.txt` explicitly states that the Google Play license check is retained and that store verification may require the original installation. Do not strip or bypass licensing, purchase entitlement, integrity or other access controls. The ads and billing libraries being packaged does not establish that they are invoked before the crash.

## Most relevant crash investigation targets

These are investigation targets, **not proven causes**:

1. `com.pairip.application.Application` and `com.pairip.licensecheck.LicenseClient`: app startup / store verification wrapper.
2. `re.coast.Launch`: custom launcher activity; inspect its lifecycle and calls into the game activity.
3. `net.apex_designs.pb3.PaybackActivity` and `libpayback3.so`: Unity/native game startup.
4. Vulkan 1.1 + ASTC LDR requirements: check device driver/feature support and Unity graphics backend initialization.
5. The APK contains `libpayback3.so` plus Android/Unity/ads native libraries. Native crash evidence is needed to distinguish game-engine faults from third-party SDK faults.

The current report also identifies a custom `re.coast.Bridge` class with an uncaught-exception handler and Android `ApplicationExitInfo` support. This may be useful for reading prior app exits, but its presence does not prove it caused or captured the user's crash.

## What can safely be changed without source

- Inspect and document the manifest, resources, DEX/smali, Unity asset layout and ELF metadata.
- Test a copy with clearly reversible, non-security-sensitive manifest/resource changes only if there is a defensible hypothesis, then compare behavior.
- Rebuild/re-signing an APK changes its signing identity; this can break package updates, Play licensing, signature checks, saved data compatibility, or native integrity checks. Any modified APK must be treated as a separate test build and verified on-device.
- Android APK decompilation cannot recreate Unity scenes, scripts, project settings, source shaders, or the original build pipeline. Re-skinning the complete in-game UI to a GTA-inspired design is not realistically achievable from this APK alone.

## Required runtime evidence

Capture immediately after one failed launch:

```bat
adb logcat -c
adb shell monkey -p net.apex_designs.pb3 1
adb logcat -d -b all -v threadtime > PB3-crash-log.txt
adb shell dumpsys package net.apex_designs.pb3
adb shell getprop ro.build.version.release
adb shell getprop ro.build.version.sdk
adb shell getprop ro.product.cpu.abilist
adb shell dumpsys gpu
```

If the app exits without a Java exception, collect native tombstones / crash buffer where permitted. The phone's Android version, ABI, free storage, and exact crash timing are necessary to choose a safe patch.

## Current status

Static analysis is complete. A root-cause fix, a fully offline build, a GTA-style in-game UI overhaul, and a working replacement APK are **not** complete or verified. The next meaningful step is runtime crash evidence plus deeper inspection of the launcher / PairIP startup path and native library metadata.
