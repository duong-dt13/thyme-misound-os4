# thyme-misound-rootless

**Mi Sound Enhancer + ACDB Tuning Switcher for Xiaomi thyme (Mi 11 Lite 5G /
Mi 11 Youth) running a HyperOS 4 "missi" shared-system GSI with the stock
thyme vendor — fully rootless, no Magisk, no adb grants.**

## What it is

The stock HyperOS 4 GSI already ships the complete native MiSound stack
(`com.miui.misound` + `android.media.audiofx.MiSound` in miui-framework +
HIDL effect HAL + `libmisoundfx.so` + ACDB tunings), but three things
prevent it from working out of the box on this combination, and the
3-way ACDB Tuning Switcher (MIUI 12.0.3 / 12.0.7 / stock) is missing.
This project fixes all of it **entirely inside the system images** — no
root, no Magisk, no post-install steps; it survives factory resets.

### What was broken (and how it's fixed in-image)

1. **App crashes / options hidden** — the GSI's SELinux policy gives the
   app's domain no read access to `ro.vendor.audio.*` gate props, and
   reflection into `android.media.audiofx.MiSound` is blocked by hidden-API
   enforcement once the app is no longer platform-signed.
   → **Fix:** the APK's every `SystemProperties` read is redirected to an
   in-app `PropShim` (hardcoded true vendor values), plus a static
   hidden-API whitelist (`/product/etc/sysconfig/hiddenapi-package-
   whitelist.xml`).
2. **App runs in the wrong SELinux domain** — a locally-signed system app
   loses `seinfo=platform` after any rescan/uninstall and lands in
   `untrusted_app_32`, losing the `audio_prop` permissions.
   → **Fix:** the signing certificate is registered as `seinfo=platform`
   in the vendor **and** product `mac_permissions.xml` (full-certificate-
   hex form). The app then runs as `platform_app_36` on every scan and can
   set/read `persist.audio.*` natively.
3. **Tuning Switcher missing** — the ROM ships only one ACDB set
   (`Tutu` = H104) and no switching mechanism.
   → **Fix:** all three ACDB sets are baked into `vendor_a`
   (`/vendor/etc/acdbdata/Tutu{,M1203,M1207}`); the app saves the choice to
   `persist.audio.thyme_tuning`; a vendor init service applies it at
   `sys.boot_completed` (before the audio HAL starts) and init restarts
   the HAL when the calfile props change.

## Behavior

- Settings ▸ Sound & vibration ▸ **Mi Sound Enhancer** — full native UI
  (scenes, EQ, headset compensation, Hi-Fi, 3D surround, sound-ID…).
- **Speaker tuning (ACDB)** row at the bottom of the effect list — pick
  `0` (MIUI 12.0.3), `1` (MIUI 12.0.7/8) or `2` (stock HyperOS) → saved →
  applies on the next reboot (stock-MIUI behavior; one audio blip as the
  HAL reloads). Unchanged choices are no-ops.
- Fully rootless: works on a clean install and after any `format data`
  with zero manual steps. Magisk can be uninstalled entirely.

## Repository layout

```
README.md                  this file
docs/
  ARCHITECTURE.md          the final design + the ROM quirks it works around
  BUILD.md                 how to rebuild everything from scratch
  VERIFICATION.md          the on-device test results
tools/
  propshim/                the patched app's smali classes + the dex build drivers
blobs/
  MiSound.apk              the final patched app (stock filename)
  misound-patch.p12        the signing keystore (storepass: misound)
  acdb_TutuM1203/M1207/    the extra ACDB tuning sets
  libs/                    libmisoundfx.so (32+64), ACDB loader libs, ADSP bins
  README.md                what each blob is and where it ships
```

## Flashable images

The 9.1 GB `super.img` is not in git — it ships as a GitHub Release
(split into ≤2 GB parts; reassemble with `copy /b` / `cat part_* >
super.img`, then `fastboot flash super super.img` on an unlocked
bootloader). `docs/BUILD.md` reproduces it from the extracted
partitions if you prefer to build it yourself.

## Key facts

- Effect UUID: `5b8e36a5-144a-4c38-b1d7-0002a5d5c51b` (misoundfx)
- Choice prop: `persist.audio.thyme_tuning` (`audio_prop`; the app's domain
  holds set+read)
- Calfile props: `persist.vendor.audio.calfile0..8` (`vendor_audio_prop`)
- ACDB dirs: `/vendor/etc/acdbdata/Tutu{,M1203,M1207}`
- App: `com.miui.misound` in `/product/priv-app/` (priv-app + permission
  whitelist)
- Boot hook: `sys.boot_completed` trigger → `/vendor/bin/misound_boot.sh`
  (`vendor_qti_init_shell` domain, started via an `init.qcom.rc` import)
