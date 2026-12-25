# Architecture & ROM quirks (success path only)

This ROM is a HyperOS 4 "missi" shared-system GSI (Android 17) combined
with the stock thyme vendor/odm/product (RKQ1.211001.001 / V816.0.4.0).
Everything below was discovered by working *with* the ROM's actual
behavior, not the AOSP defaults.

## 1. The ROM's init parses only `/vendor/etc/init/hw/*.rc`

`/vendor/etc/init/` contains ~141 rc files, but **init never parses them**
(proof: services defined there — netmgrd, qcrild — have no `init.svc`
state, while the same services run from definitions in the hw monoliths).
Only `/vendor/etc/init/hw/*.rc` is parsed, and those are imported
**explicitly by name** from `init.qcom.rc` (plus `init.target.rc`,
`init.qcom.usb.rc`, …).

**Consequence:** a dropped-in rc file is silently ignored. The tuning
loader must live in `hw/` **and** be imported. Done by adding one line to
`init.qcom.rc`:

```
import /vendor/etc/init/hw/misound_tuning.rc
```

(Imports of missing files are tolerated — `init.qcom.test.rc` proves it.)

## 2. init rejects `on property:` triggers on unexported properties

Android 14+ init hardening: `ParseTriggers() failed: unexported property
trigger found: <name>` for any `persist.*` property that lacks an
**exact** entry in the platform property_contexts. Adding an exact entry
does not help either — on this ROM even the stock vendor triggers
(`persist.debug.trace…` in init.qcom.rc) are rejected. **Property
triggers on persist props simply do not work here.**

**Consequence:** the selection cannot be done by init triggers. Instead
the loader is hooked to `sys.boot_completed` (proven to fire) and reads
the saved choice itself via `getprop`:

```
on property:sys.boot_completed=1
    start misound_boot
```

## 3. The selector domain needs one policy rule the platform lacks

`vendor_qti_init_shell` holds `allow vendor_qti_init_shell
vendor_audio_prop property_service { set }` natively (it's how QC scripts
set audio props) but has **no** `audio_prop` file read. The ODM ships a
**precompiled policy** (`/odm/etc/selinux/precompiled_sepolicy`) that
takes precedence over everything, so vendor CIL edits never load.

**Consequence:** two changes:
- Delete `/odm/etc/selinux/precompiled_sepolicy` from the odm image. init
  then falls back to compiling the policy from the full CIL source set
  (verified present: `system_a` plat CIL + mappings + genfs, system_ext,
  product, vendor CILs). Boot succeeds with the compiled policy.
- Add the missing rule to `vendor_sepolicy.cil`:

```
(allow vendor_qti_init_shell audio_prop (file (read getattr map open)))
```

The selector then reads `persist.audio.thyme_tuning` natively.

## 4. The app's SELinux domain resets to untrusted after any rescan

`seinfo` (and thus the SELinux domain) is derived from the signing
certificate via `mac_permissions.xml`. A locally-signed system app loses
`seinfo=platform` after uninstall/rescan → domain `untrusted_app_32` →
the `audio_prop` set/read rules (which target `platform_app_36`) stop
applying → the save path breaks.

**Consequence:** register the signing certificate as `seinfo=platform` in
**both** `vendor_mac_permissions.xml` and `product_mac_permissions.xml`.
This ROM's parser matches the **full-certificate-hex** form only (a
SHA-256-hash entry is ignored — the shipped `ssgapp` hash entry never
matches). Then the app is `platform_app_36` on every scan:

```
allow platform_app_36 audio_prop property_service { set }
allow platform_app_36 audio_prop file { read getattr map open }
```

…both of which the platform policy already grants.

## 5. Priv-app migration for signature permissions

The app calls `Settings.Global.putInt` (the MIUI toggles), which needs
`WRITE_SECURE_SETTINGS` — `signature|privileged`, not granted to a
non-platform-signed app. `pm grant` from adb is refused on this ROM
(shell lacks `GRANT_RUNTIME_PERMISSIONS`).

**Consequence:** move the APK to `/product/priv-app/MiSound/` and add
`/product/etc/permissions/privapp-permissions-misound.xml` whitelisting
`WRITE_SECURE_SETTINGS` (+ `MODIFY_AUDIO_ROUTING`, `STATUS_BAR`,
`START_FOREGROUND_SERVICES_FROM_BACKGROUND`). PM grants them at scan,
format-proof, no root.

## 6. Hidden-API enforcement

The app reflects into `android.media.audiofx.MiSound.<init>(int,int)`.
After losing the platform signature, hidden-API enforcement masks the
constructor (`NoSuchMethodException` → `ExceptionInInitializerError` →
crash at app start).

**Consequence:** `/product/etc/sysconfig/hiddenapi-package-
whitelist.xml` (`<hidden-api-whitelisted-app package="com.miui.misound"/>`)
— static, package-based exemption. As a belt-and-braces first line,
`PropShim.<clinit>` also applies `VMRuntime.setHiddenApiExemptions("L")`
via meta-reflection (may be flaky on future ART builds; the whitelist is
the durable fix).

## 7. The app's property reads must be self-contained

The GSI policy gives the app's domain no read on `vendor_audio_prop`, so
every `ro.vendor.audio.*` gate read fails → the effect factory takes the
legacy Dirac branch → `DiracEqualizer` crashes
(`Cannot initialize effect engine ec7178ec -3`) and Harman/scenes/Hi-Fi
rows are hidden.

**Consequence:** the APK's every `android.os.SystemProperties` usage
(direct invokes + `Class.forName` reflection sites) is redirected to
`com.miui.misound.patch.PropShim`, which answers the 19 known
`ro.vendor.audio.*` / `persist.vendor.audio.hifi` keys with the true
thyme vendor values and delegates everything else to the real API. No
SELinux read rules needed.

## 8. FUSE blocks cross-app `Android/data` access

MediaProvider's FUSE denies other callers access to another app's
`Android/data` regardless of uid/groups/capabilities (verified: even a
root-uid service without `dac_read_search` is denied). File-based app →
service channels therefore cannot work; the choice travels via a
property instead.

## The final flow

```
app (platform_app_36)
  └─ saves persist.audio.thyme_tuning = 0|1|2      [audio_prop, native allow]

init @ sys.boot_completed
  └─ starts misound_boot.sh (vendor_qti_init_shell)
       └─ reads the choice (audio_prop read: image CIL rule)
       └─ sets persist.vendor.audio.calfile0..8    [vendor_audio_prop set, native]
            └─ calfile0 change fires init's restart triggers
                 └─ init restarts android.hardware.audio.service
                      └─ HAL loads the chosen ACDB tuning  ✅
```

One audio blip per change; unchanged choices are no-ops. Reboot-to-apply
matches stock MIUI behavior.
