# IAmTheDarkOne — Asus ROG Phone 5 / 5s kernel

Kernel source for the **ASUS ROG Phone 5 / 5s** (codename **anakin**, SM8350 / lahaina).

**Brand:** `CONFIG_LOCALVERSION=-IAmTheDarkOne` (uname shows `…-IAmTheDarkOne…`).

This tree is a fork of [ViP3R-KERNELs/kernel_asus_ANAKIN_ROG5](https://github.com/ViP3R-KERNELs/kernel_asus_ANAKIN_ROG5) (Kirisakura-based, Linux 5.4). The stock Android Common Kernel patch-submission notes and unrelated third-party driver docs that shipped in the upstream README have been removed — they do not apply here.

## Project goals

This kernel is part of a broader effort to bring **modern Android** to the **ROG Phone 5s** — ASUS stopped at Android 13, and we want a current, maintained OS on this hardware.

The target stack:

| Layer | Goal |
|-------|------|
| **ROM** | LineageOS 24 (Android 17) as the daily-driver base |
| **Root** | Magisk (or equivalent) for system-level access and module support |
| **NetHunter** | Kali NetHunter on top — USB Wi-Fi monitor/injection, chroot tooling, pentest workflow |

The kernel has to satisfy all three at once: boot a modern GKI-style Lineage build, expose what Magisk needs, and keep the NetHunter extras (injection drivers, USB-C dock passthrough) that make the 5s usable as a portable lab device. Config choices like `anakin_nethunter_defconfig` and the 5S fingerprint driver work reflect that — not a stock-only or NetHunter-only tree.

Related repos: [Asus-ROG-Phone-5s-DeviceTree](https://github.com/mantarthedarkone/Asus-ROG-Phone-5s-DeviceTree) (Lineage device tree), vendor blobs (private, extracted from stock firmware).

## Repositories

| Remote | URL | Role |
|--------|-----|------|
| **origin** | https://github.com/mantarthedarkone/Asus-ROG-Phone-5s-Kernel | This fork |
| **upstream** | https://github.com/ViP3R-KERNELs/kernel_asus_ANAKIN_ROG5 | Kirisakura / ViP3R base |

## Branches

| Branch | Purpose |
|--------|---------|
| `lineage-23.2` | LineageOS 23.2 (Android 16) ROM kernel, built by the device tree (`repo sync` default) |
| `lineage-23.2-jul16-running` | **Stable kernel** (`5.4.241-IAmTheDarkOne-Stable`): exact source of the tested KernelSU build, verified by rebuild; KernelSU v0.9.5 submodule |
| `master_release_t_1` | Tracks upstream ViP3R release branch |

## What changed in this fork

Our work sits on top of the ViP3R tree in commit `208ccfc99` (*anakin: 5S fingerprint + NetHunter/dock defconfig*):

- **`drivers/input/fingerprint2nd/Kconfig`** — re-gated `GOODIX_FINGERPRINT_2ND` onto `MACH_ASUS_ZS673KS` so the **5S (SAKE) Goodix UDFPS** driver builds on the working ROG5 board without enabling `MACH_ASUS_SAKE` (which collides on `g_ASUS_prjID` in `init/main.c`).
- **`arch/arm64/configs/anakin_nethunter_defconfig`** — daily-driver / NetHunter config with:
  - `CONFIG_GOODIX_FINGERPRINT=m` (primary module) — stock default; late-load after DRM
    via Magisk module `anakin_gf_spi` (built-in `=y` probed too early → reboots / no panel)
  - `# CONFIG_GOODIX_FINGERPRINT_2ND is not set` (SAKE product path; wrong for this WW unit)
  - `# CONFIG_COMPAT_VDSO is not set` (avoids needing `arm-linux-gnueabi`; `CONFIG_COMPAT=y` still fine)
  - USB Wi-Fi monitor/injection drivers (`88XXAU`, `RTL8188EU`, `ATH9K_HTC`, etc.)
  - USB-C dock support (AX88179, CDC Ethernet/NCM, UAS, USB audio, DP altmode)

> **5S fingerprint note (corrected from stock extract):** WW factory ships the
> **primary** `gf_spi` driver (`CONFIG_GOODIX_FINGERPRINT`), with regulator
> power + DRM panel callbacks — not `GOODIX_FINGERPRINT_2ND`. Only one of the
> two can be built-in (shared symbols).

## Building

### Stable kernel (recommended)

```bash
git clone --recurse-submodules -b lineage-23.2-jul16-running \
    https://github.com/mantarthedarkone/Asus-ROG-Phone-5s-Kernel.git
cd Asus-ROG-Phone-5s-Kernel
CLANG_DIR=/path/to/clang-r450784e ./build_stable.sh
```

Needs Android clang **14.0.7 (r450784e)** and aarch64 binutils. Output:
`out_stable/arch/arm64/boot/Image`, `uname -r` = `5.4.241-IAmTheDarkOne-Stable`.
Repack it into your boot image keeping the existing ramdisk (boot header v3).

`arch/arm64/configs/anakin_jul16_running.config` is the exact config of the
original `g549fb70c9d85-dirty` build; `anakin_stable_defconfig` differs from it
only in the version string. `/proc/config.gz` intentionally reports the stock
config (upstream "Use the stock config for /proc/config.gz").

### Other configs

Requires a Clang/LLVM toolchain and standard arm64 cross tools. From the repo root:

```bash
export PATH=/path/to/clang/bin:$PATH
export ARCH=arm64 SUBARCH=arm64

make O=out ARCH=arm64 \
  CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm \
  OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip \
  READELF=llvm-readelf HOSTCC=clang HOSTCXX=clang++ \
  CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_COMPAT=arm-none-eabi- \
  anakin_nethunter_defconfig

make O=out -j$(nproc)
```

Boot image output: `out/arch/arm64/boot/Image`. Wrap with your device DTB / `vendor_boot` flow as usual.

QGKI builds need `ASUS_BUILD_PROJECT=ZS673KS` in the environment (see `build_stable.sh`).

### Vendor DTS / DTBs (from ASUS GPL)

`arch/arm64/boot/dts/vendor/` is imported from the official ASUS kernel-src tarball
(`ASUS_I005_1-33.0210.0210.200-kernel-src.tar.gz`).

| Artifact | Source |
|----------|--------|
| Base multi-DTB | `lahaina.dtb`, `lahaina-v2.dtb`, `lahaina-v2.1.dtb` |
| Board DTBOs | `ZS673KS-*-overlay.dtbo`, `ZS676KS-*-overlay.dtbo` |

Build DTBs + pack `dtbo.img`:

```bash
# from parent project
./build_dtbs.sh
# → kernel_src/out_dtb/collected/prebuilt_dtb/dtb{0,1,2}.dtb
# → kernel_src/out_dtb/collected/dtbo/ZS*.dtbo
# → kernel_src/out_dtb/collected/dtbo.img  (also installs device prebuilt/)
```

Requires `CONFIG_BUILD_ARM64_DT_OVERLAY=y` (in `anakin_nethunter.config`),
`ASUS_BUILD_PROJECT=ZS673KS`, and host `mkdtboimg`.

On `33.0210.0210.200` sources, base DTBs and DTBO **payloads are bit-identical**
to factory images. Device tree still uses `BOARD_PREBUILT_*` dirs so ABL only
sees the filtered multi-DTB (not the full unfiltered `make dtbs` zoo).

## LineageOS integration

In a Lineage checkout, this repo is pulled as `kernel/asus/sm8350` via the anakin local manifest:

```xml
<project name="mantarthedarkone/Asus-ROG-Phone-5s-Kernel"
         path="kernel/asus/sm8350"
         remote="github"
         revision="lineage-23.2" />
```

For local iteration without pushing, symlink this tree into the Lineage checkout (see `overlay-anakin.sh` in the parent project).

## Device context

| Item | Value |
|------|-------|
| Codename | `anakin` |
| Models | ROG Phone 5 / 5s (`ZS673KS`, `ASUS_I005D`) |
| SoC | Qualcomm SM8350 (Snapdragon 888 / 888+) |
| Platform | `lahaina` |
| Stock baseline | Android 13, WW `33.0210.0210.200` |

Further bring-up notes (fingerprint, `vendor_boot`, kernel config rationale) live in the device-tree project under `Code/anakin-los/`.

## Upstreaming changes

Patches here are device- and fork-specific. If you want to contribute back to ViP3R-KERNELs, rebase onto `upstream/master_release_t_1` and open a PR there. Do not expect Android GKI / AOSP common-kernel submission rules to apply to this tree.
