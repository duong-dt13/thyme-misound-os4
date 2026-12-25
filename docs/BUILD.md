# Rebuilding from scratch

All steps operate on extracted partition images (EROFS, unpacked with
`extract.erofs` into per-partition work trees with `config/*_fs_config` +
`config/*_file_contexts` for ownership/labels).

## 0. Prerequisites

- Unpacked partitions (7 images: mi_ext, mi_product, odm, product, system,
  system_ext, vendor) + their work trees and the saved
  `work/info/lp_header_1MiB.bin` (verbatim LP geometry + 3 metadata slots)
- JDK 21, apktool (2.11.1), erofs-tools (mkfs.erofs/fsck.erofs v1.9.4),
  build-tools (zipalign, apksigner)
- The ROM's original `MiSound.apk` (from `product_a/root/app/MiSound/`)
- A signing keystore for the app (any key; the cert is registered in the
  images — see step 4)

## 1. Patch the APK (PropShim + Tuning UI)

1. `apktool d -f MiSound.apk` → full decode.
2. `patch_smali.py`: replace every `Landroid/os/SystemProperties;` type
   ref and `"android.os.SystemProperties"` reflection string with
   `com.miui.misound.patch.PropShim` (leave `miui.os.SystemProperties`
   strings alone — that class doesn't exist on this ROM).
3. Add the four smali classes from `tools/propshim/`:
   - `PropShim` — the property shim (gate values hardcoded; also applies
     `setHiddenApiExemptions` in `<clinit>` and provides the tuning API)
   - `Tuning`, `Tuning$Pick`, `Tuning$Click` — the tuning dialog + choice
     saving
4. Patch `com/miui/misound/f.smali`:
   - call `thymeTuningRow()` right after the `effect_setting` category
     (`->m`) is stored in `onCreatePreferences`
   - append the `thymeTuningRow()` method (adds a
     `miuix.preference.TextPreference` row; opens the dialog on click)
5. Assemble: `java -cp apktool.jar AsmDriver <smaliDir> 33 classes.dex`
   (see `tools/propshim/AsmDriver.java`; compile the drivers first:
   `javac -cp apktool.jar AsmDriver.java BaksmaliDriver.java`).
6. Repack: new `classes.dex`, drop `META-INF/CERT.*`, copy all other
   entries byte-identically.
7. `zipalign -f 4` then `apksigner sign --ks <keystore>`.

## 2. Image edits

**product_a** (app side):
- Replace `root/app/MiSound/MiSound.apk` with the patched APK (move to
  `root/priv-app/MiSound/` — see step 4)
- Add `root/etc/sysconfig/hiddenapi-package-whitelist.xml`:
  ```xml
  <permissions>
      <hidden-api-whitelisted-app package="com.miui.misound" />
  </permissions>
  ```
- Add `root/etc/permissions/privapp-permissions-misound.xml`:
  ```xml
  <permissions>
      <privapp-permissions package="com.miui.misound">
          <permission name="android.permission.WRITE_SECURE_SETTINGS"/>
          <permission name="android.permission.MODIFY_AUDIO_ROUTING"/>
          <permission name="android.permission.STATUS_BAR"/>
          <permission name="android.permission.START_FOREGROUND_SERVICES_FROM_BACKGROUND"/>
      </privapp-permissions>
  </permissions>
  ```
- Add matching `config/product_a_fs_config` + `product_a_file_contexts`
  lines (`0 0 0755` dirs / `0 0 0644` files; label `system_file`).

**system_a** (platform policy input):
- Append to `root/system/etc/selinux/plat_property_contexts`:
  ```
  persist.audio.thyme_tuning  u:object_r:audio_prop:s0 exact int
  ```

**vendor_a**:
- `root/etc/selinux/vendor_mac_permissions.xml`: append
  ```xml
  <signer signature="<FULL CERT HEX of the app signing key>"><seinfo value="platform"/></signer>
  ```
  (full DER hex, NOT a hash — this ROM's parser ignores hash form)
- `root/etc/selinux/vendor_sepolicy.cil`: append
  ```
  (allow vendor_qti_init_shell audio_prop (file (read getattr map open)))
  ```
- Add `root/etc/selinux/vendor_mac_permissions.xml` cert to
  `root/etc/selinux/plat_pub_versioned.cil`?? — no: the cert lives in the
  mac_permissions file only.
- `root/etc/init/hw/misound_tuning.rc` (see ARCHITECTURE.md for content:
  `sys.boot_completed` trigger + `misound_boot` service + the three
  calfile0 HAL-restart triggers)
- `root/bin/misound_boot.sh` (reads the choice, sets the 9 calfile props)
- `root/etc/init/hw/init.qcom.rc`: add
  `import /vendor/etc/init/hw/misound_tuning.rc` after the existing
  imports
- Bake the ACDB sets into `root/etc/acdbdata/TutuM1203/` + `TutuM1207/`
  (from the thyme vendor pull; they are byte-identical to the repo's
  `TutuH104`/`TutuM1203`/`TutuM1207` sets)
- Update `config/vendor_a_fs_config` + `vendor_a_file_contexts` for the
  new files (`0 2000 0755` for /bin scripts; label
  `vendor_qti_init_shell_exec` for the script, `vendor_configs_file` for
  the rc)

**product_a (priv-app migration)**:
- Move the APK: `root/app/MiSound/MiSound.apk` →
  `root/priv-app/MiSound/MiSound.apk`; remove the old dir
- fs_config: `/priv-app` `0 0 0755`, `/priv-app/MiSound` `0 0 0755`,
  `/priv-app/MiSound/MiSound.apk` `0 0 0644`; drop the `/app/MiSound*`
  lines
- file_contexts: same labels (`system_file`)

**odm_a**:
- **Delete** `root/etc/selinux/precompiled_sepolicy` (forces the CIL
  fallback; keep the three `.sha256` marker files — harmless)
- Remove the stale fs_config/file_contexts lines for it

## 3. Rebuild the partitions

Each partition: `mkfs.erofs -zlz4hc -T 1199145600 -U <original UUID>
--fs-config-file=… --file-contexts=… <out>.img <worktree>/root`
(UUIDs/timestamps are in each `work/<part>/info/mkfs_options.txt`).
Then `fsck.erofs -p` and zero-pad each image back to its **original
partition size** (so the original LP layout stays byte-valid).

## 4. Rebuild super.img (no lpmake needed)

Write the saved LP header blob (`work/info/lp_header_1MiB.bin` —
verbatim geometry + all 3 metadata slots) at offset 0, then place each
partition image at its original extent:

| Partition | sector | size |
|---|---|---|
| mi_ext_a | 2048 | 175,026,176 |
| mi_product_a | 344064 | 4,096 |
| odm_a | 346112 | 696,320 |
| product_a | 348160 | 3,174,936,576 |
| system_a | 6549504 | 1,008,902,144 |
| system_ext_a | 8521728 | 908,955,648 |
| vendor_a | 10297344 | 1,250,889,728 |

truncate to 9,126,805,504 B, then verify each region's SHA-256 against
the source partition image.

## 5. Register the signing key in the images

The keystore cert (full DER, hex) is embedded in
`vendor_mac_permissions.xml` (step 2). Extract it once with:
`keytool -exportcert -keystore <ks> -storepass <pw> -alias <alias> -file
cert.der` → hex-encode. Every rebuild must use the **same** key (the cert
is what grants `seinfo=platform`).

## 6. Flash

```
adb reboot bootloader
fastboot flash super super.img
fastboot reboot
```
(unlocked bootloader; raw image accepted as-is)
