# On-device verification (success path)

All checks performed on the final flashed image, **after a factory reset
with Magisk uninstalled** (`pm list packages | grep magisk` → 0). No
bootfix, no injected rules, no adb grants.

## Final state

| # | Check | Method | Result |
|---|---|---|---|
| 1 | App location | `pm path com.miui.misound` | `/product/priv-app/MiSound/MiSound.apk` |
| 2 | SELinux domain (fresh scan) | `/proc/<pid>/attr/current` | `u:r:platform_app_36:s0` |
| 3 | UI save persisted | `getprop persist.audio.thyme_tuning` | `0` / `1` / `2` as picked |
| 4 | Selector ran at boot | `getprop init.svc.misound_boot` | `stopped` (oneshot completed) |
| 5 | Selector log | `logcat -d -s misound_tuning` | `applied tuning N (/vendor/etc/acdbdata/…); init restarts the audio HAL` |
| 6 | Priv-app whitelist | `dumpsys package` | `WRITE_SECURE_SETTINGS granted=true` |
| 7 | Effect chain | `logcat` | `MiSoundUtils: initialize, mInitialized=true` |
| 8 | App crashes | `logcat -b crash` | 0 |
| 9 | Selector prop read | avc during run | **no denials** (image CIL rule) |
| 10 | Calfiles applied | getprop | chosen ACDB set's paths |
| 11 | HAL reload | init trigger | audio blip at boot, then stable |
| 12 | Tuning switch across reboot | user-tested | stock → 1203 → 1207 → stock ✅ |

## Behavior summary

- **Pick in UI** → saved to `persist.audio.thyme_tuning` (native
  `audio_prop` permissions of `platform_app_36`)
- **Reboot** → at `sys.boot_completed` the vendor selector reads the
  choice and sets the 9 calfile props; the calfile0 change fires init's
  restart triggers; the audio HAL reloads with the chosen ACDB tuning
- **Unchanged choice** → no property change, no restart (no loops)
- **Factory reset** → everything works again with zero manual steps
- **Magisk** → not required; can be uninstalled entirely

## Known non-issues (expected denials, harmless)

- `platform_app_36` reads of `vendor_audio_prop` / `vendor_display_prop`
  / `vendor_frc_prop` (the app's fallback reads and other subsystems) —
  the PropShim answers the gate reads in-process, so the app works
- `bootanim`, `com.miui.home`, sogou input method: `vendor_audio_prop`
  read denials — unrelated to this project
