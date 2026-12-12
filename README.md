# IAmTheDarkOne kernel for the ASUS ROG Phone 5 / 5s

Kernel source for the **ASUS ROG Phone 5 / 5s** (codename **anakin**, SM8350 / lahaina,
Linux 5.4), used by the unofficial LineageOS 23.2 build in
[Asus-ROG-Phone-5s-DeviceTree](https://github.com/mantarthedarkone/Asus-ROG-Phone-5s-DeviceTree).

This tree is a fork of [ViP3R-KERNELs/kernel_asus_ANAKIN_ROG5](https://github.com/ViP3R-KERNELs/kernel_asus_ANAKIN_ROG5)
(Kirisakura-based), with the ASUS GPL release `33.0210.0210.200` on top.

## Branches

| Branch | Purpose |
|--------|---------|
| `lineage-23.2-stable` | **The kernel the ROM ships.** Exact source of the tested KernelSU build (verified by rebuild), KernelSU v0.9.5 as a submodule, `build_stable.sh`. Rebuilt `uname -r`: `5.4.241-IAmTheDarkOne-Stable` (the image in the current packages is the original July build of the same source, `5.4.241-IAmTheDarkOne-qgki-g549fb70c9d85-dirty`) |
| `lineage-23.2-oc` | **IAmTheDarkOne-MaxPower**: Stable plus one extra Adreno 660 GPU step at **850 MHz** (`anakin_maxpower_defconfig`, `build_maxpower.sh`). Optional download `boot-MaxPower.img`; selected with the MaxPower profile in the ROM's Anakin Control app. `uname -r`: `5.4.241-IAmTheDarkOne-MaxPower` |
| `lineage-23.2` | Kernel the device tree builds in-tree (`kernel/asus/sm8350`, `anakin_qgki_defconfig`). **Known issue:** this in-tree build panics about 7 s into boot (msm DRM probe, `drm_gem_object_put` double free), so the ROM's boot image currently carries the Stable kernel instead. Help welcome |

## Building the Stable kernel

```bash
git clone --recurse-submodules -b lineage-23.2-stable \
    https://github.com/mantarthedarkone/Asus-ROG-Phone-5s-Kernel.git
cd Asus-ROG-Phone-5s-Kernel
CLANG_DIR=/path/to/clang-r450784e ./build_stable.sh
```

Needs Android clang **14.0.7 (r450784e)** and aarch64 binutils. Output:
`out_stable/arch/arm64/boot/Image`. Repack it into a boot image (header v3)
keeping the existing ramdisk, e.g. with `unpack_bootimg.py` / `mkbootimg.py`
from AOSP `system/tools/mkbootimg`.

- `arch/arm64/configs/anakin_jul16_running.config`: exact config of the
  original July 16 build (`g549fb70c9d85-dirty`).
- `anakin_stable_defconfig`: the same config with only the version string changed.
- `/proc/config.gz` intentionally reports the stock config (upstream
  "Use the stock config for /proc/config.gz").
- QGKI builds need `ASUS_BUILD_PROJECT=ZS673KS` in the environment (set by `build_stable.sh`).

## MaxPower (GPU overclock)

`lineage-23.2-oc` adds `CONFIG_ADRENO_MAXPOWER_OC` (kgsl, `adreno.c`): at probe it
inserts extra GPU power levels above the device tree's top level (840 MHz),
copying its bus/ACD settings with a chosen voltage corner. The kernel boots
capped at the stock top level; userspace raises the cap through
`/sys/class/kgsl/kgsl-3d0/max_gpuclk`.

| Option | MaxPower value | Meaning |
|--------|---------------|---------|
| `ADRENO_MAXPOWER_STEPS` | 1 | extra levels |
| `ADRENO_MAXPOWER_STEP_MHZ` | 10 | spacing (840 -> 850) |
| `ADRENO_MAXPOWER_CORNER` | 416 | voltage corner (`RPMH_REGULATOR_LEVEL_TURBO_L1`) |
| `ADRENO_MAXPOWER_DROP_LOW` | 0 | slowest levels dropped to stay within the GMU's 11-level DCVS table |

Tested limits on one unit: 850 MHz stable; 860-870 MHz times out the GMU
(`Failed to set GPU perf idx`); 900 MHz freezes the SoC. CPU overclocking is not
possible: the EPSS frequency table is set by signed firmware.

```bash
git clone --recurse-submodules -b lineage-23.2-oc \
    https://github.com/mantarthedarkone/Asus-ROG-Phone-5s-Kernel.git
cd Asus-ROG-Phone-5s-Kernel
CLANG_DIR=/path/to/clang-r450784e ./build_maxpower.sh   # out_maxpower/
```

## What this fork changes

- **Fingerprint:** WW units use the **primary** Goodix `gf_spi` driver
  (`CONFIG_GOODIX_FINGERPRINT`, regulator power + DRM panel callbacks), not
  `GOODIX_FINGERPRINT_2ND`. Only one of the two can be built in (shared
  symbols). `drivers/input/fingerprint2nd/Kconfig` is re-gated onto
  `MACH_ASUS_ZS673KS` so the 5S variant can still be built for testing.
- **NetHunter / pentest extras** (`anakin_nethunter_defconfig`): USB Wi-Fi
  monitor/injection drivers (`88XXAU`, `RTL8188EU`, `ATH9K_HTC`, ...), USB-C
  dock support (AX88179, CDC Ethernet/NCM, UAS, USB audio, DP alt mode).
- **KernelSU** v0.9.5 (Stable branch).
- **WireGuard:** `net/wireguard` is vendored (wireguard-linux-compat
  1.0.20220627) instead of being fetched at build time.
- LineageOS 23.2 build fixes (bionic `sched_param` clash, clang r563880c).

## Device tree blobs (DTB / DTBO)

`arch/arm64/boot/dts/vendor/` comes from the official ASUS kernel source
(`ASUS_I005_1-33.0210.0210.200-kernel-src.tar.gz`). On these sources the base
DTBs and DTBO payloads build bit-identical to the factory images. The ROM
still uses the stock DTB/DTBO extracted from the firmware (`setup-blobs.sh` in
the device tree), because the kernel's multi-DTB also packs non-lahaina
boards that ABL rejects. Building DTBOs needs `CONFIG_BUILD_ARM64_DT_OVERLAY=y`,
`ASUS_BUILD_PROJECT=ZS673KS` and host `mkdtboimg`.

## LineageOS integration

The device tree's local manifest pulls this repo as `kernel/asus/sm8350`:

```xml
<project name="mantarthedarkone/Asus-ROG-Phone-5s-Kernel"
         path="kernel/asus/sm8350"
         remote="github"
         revision="lineage-23.2" />
```

## Device

| Item | Value |
|------|-------|
| Codename | `anakin` |
| Models | ROG Phone 5 / 5s (`ZS673KS` / `ZS676KS`, `ASUS_I005D`) |
| SoC | Qualcomm SM8350 (Snapdragon 888 / 888+) |
| Platform | `lahaina` |
| Stock baseline | Android 13, WW `33.0210.0210.200` |

## License

GPL-2.0, like the Linux kernel. Upstream contributions: rebase onto the
ViP3R-KERNELs tree and open a PR there.
