# Performance notes

## 2026-12-16

Two changes, each measured before and after on a Windows 11 x64 machine
(other builds were running on it at the same time, so timings were interleaved
and the median is reported).

| Metric | Before | After |
| --- | --- | --- |
| Release APK size (`flutter build apk --release`) | 180.3 MiB (189,016,036 B) | 82.1 MiB (86,068,732 B) |
| `lib/arm64-v8a` inside the APK | 58.6 MiB (stored) | 26.3 MiB (deflated) |
| On-device footprint, arm64 phone (APK + extracted libs, computed) | 180.3 MiB | 140.7 MiB (82.1 + 58.6) |
| Name sort of a 29,223-entry folder (Dart AOT, x64, median of 15, 3 runs) | 98–108 ms | 31–33 ms |

### 1. Compressed native libraries in the APK

The app ships as one sideloaded APK with three ABIs (arm64-v8a, armeabi-v7a,
x86_64). `libvlc.so` alone is 37–47 MB per ABI. With `minSdk >= 23`, AGP stores
native libraries uncompressed (`extractNativeLibs=false`), so every ABI was
carried at full size. `packaging.jniLibs.useLegacyPackaging = true` in
`android/app/build.gradle.kts` deflates them; Android extracts only the
device's ABI at install time.

Trade-off: installation takes a little longer (extraction), and the device
keeps the compressed APK plus the extracted libraries of its own ABI. Since
the APK carries three ABIs, that is still about 40 MiB less on disk than the
uncompressed APK.

Method:

```sh
flutter build apk --release   # JDK 21 (Gradle 8.14 does not run on JDK 25)
python apkstat.py app-release.apk   # zipfile: per-ABI sizes, stored vs deflated
aapt2 dump xmltree --file AndroidManifest.xml app-release.apk | grep extractNativeLibs
apksigner verify app-release.apk
```

`extractNativeLibs` is `false` before and `true` after. The table was measured
on commit 75deeda; rebased onto 1e4ae24 (which adds the dcerpc library), the
release APK with this change is 82.3 MiB (86,315,968 B). The APK was not
installed and launched on a device in this pass: the only emulator was in use
by another job and could not run a second instance.

### 2. Name sort lowercases each name once

`_compareNames` lowercased both names on every comparison, so sorting a large
folder by name (the default sort, also used for non-media files on every
re-sort, including the 1.5 s duration re-sort) allocated about two strings per
comparison. `sortByName` in `lib/utils/name_sort.dart` lowercases each name
once, sorts records, and writes the items back. The order is the same
(`test/name_sort_test.dart` checks it against the pairwise comparator).

Method: a standalone Dart program, compiled with `dart compile exe`, sorts
29,223 generated names (`VID_2023xxxxxxxx_i.mp4` style) with
`list.sort(compareNames)` and with `sortByName`, interleaved, 15 runs each,
and checks that both orders match. Phones are slower than this desktop CPU, so
the absolute times on a device are higher; the ratio is what was measured.

### Not changed

- Dropping the x86_64 ABI (66 MiB uncompressed) or building per-ABI APKs would
  shrink the download further, but it changes which devices can install the
  single published APK (emulators, x86 Chromebooks) and the release workflow.
- `imageMemoryCache` in `parallel_thumbnail_loader.dart` is written to but never
  read (only by the unused `PerformanceMonitor`). Thumbnails are ~20–40 KB and
  the cache holds at most 20 of them, so removing it saves little.
- The grid already uses `GridView.builder`, `ResizeImage` for thumbnails,
  native image/video thumbnail generation with an isolate fallback, and native
  windowed SMB reads written straight to file, so these were left alone.
- `build()` copies `items.where(_matchesFilters)` on every rebuild: about
  1.1 ms for 29,223 items with no filter (Dart AOT, x64, median of 200).
  Reusing `items` directly when no filter is active is not safe as is: move
  and delete remove entries from `items` in place between rebuilds, and the
  grid builder reads the list lazily while scrolling, so it relies on the
  snapshot. Left for a change that makes those updates copy-on-write.
- Runtime RAM/CPU on a device with a real share was not measured (no
  emulator available and no real SMB share used).
