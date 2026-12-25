# Blobs

Everything needed to run/rebuild the MiSound feature — **no images**
(the flashable `super.img` is distributed separately via GitHub Release;
see the repo README).

| File | What | Notes |
|---|---|---|
| `MiSound.apk` | The final patched app (PropShim + tuning UI) — stock filename | 17,856,844 B; ships at `/product/priv-app/MiSound/MiSound.apk` |
| `misound-patch.p12` | The app signing keystore | **storepass: `misound`, alias: `misoundpatch`.** The cert hex is embedded in the images' mac_permissions — rebuilding with a different key breaks `seinfo=platform` |
| `acdb_TutuM1203/`, `acdb_TutuM1207/` | The extra ACDB tuning sets | Baked into `/vendor/etc/acdbdata/`; the stock `Tutu` (H104) set ships with the ROM |
| `libs/lib_32/libmisoundfx.so`, `libs/lib_64/libmisoundfx.so` | The MiSound effect library | `/vendor/lib{,64}/soundfx/` — registered in `/vendor/etc/audio_effects.xml` (UUID `5b8e36a5-…`) |
| `libs/libacdbloader.so`, `libacdbrtac.so`, `libacdb-fts.so` | The ACDB loader chain | `/vendor/lib/` — reads `persist.vendor.audio.calfile0..8` |
| `libs/adsp/misound_res*.bin` (5 files) | ADSP resources for the effect | `/vendor/lib/rfsa/adsp/` |

These libraries and bins are already inside the vendor partition of the
shipped images; they're included here so the feature can be rebuilt or
sideloaded onto a compatible thyme vendor without re-extracting the
partition.
