# RG350M-SYS

[Deutsch](README.md) | **English**

Custom firmware for the Anbernic RG350M, based on the current OpenDingux Buildroot
(Linux 6.8, Mesa/etnaviv), with:

- **EmulationStation** (RetroPie, GLES2 renderer, without libVLC) as the front end
- **RetroArch** 1.22.2 (official OpenDingux beta target, IPU scaling)
- **32 libretro cores**, chosen by what runs smoothly on the JZ4770 (1 GHz MIPS)
- **HDMI output** that switches automatically when a cable is plugged in
- GMenu2X remains available for OPK apps (ES → Tools)

## Cloning

Buildroot is included as a submodule (OpenDingux, pinned):

```sh
git clone --recurse-submodules https://github.com/bonbon08/rg350m-sys.git
```

## Building

```sh
./build.sh            # build the complete image (takes several hours the first time)
./build.sh clean      # rebuild everything
./build.sh <package>-rebuild   # rebuild one package, e.g. emulationstation-rebuild
```

Result: `output/images/rg350m-sys.img` (and `.img.xz`).

The actual build (output, downloads, ccache, tens of GB) lives outside the source tree in
`~/rg350m-build` (change it with `RG350M_BUILD_DIR`). `output/` and `output-testrig/` are only
links to it, so that Nextcloud and similar tools do not upload any of it.

### Test image

```sh
./build.sh testrig    # image with USB network, SSH and self-test, written to output-testrig/
```

The device is then reachable over the USB cable at `192.168.7.2` (host: `192.168.7.1/24`),
login `od`. `./build.sh testrig` builds your own SSH keys (`~/.ssh/id_*.pub`) into the image
(they do not end up in Git), so SSH works without a password. For an image without your key,
`./sshkey.sh` adds it afterwards. `rg350m-selftest` checks the system, cores, EmulationStation
and GMenu2X and writes a log to `/media/data/local/home/selftest/`.

If EmulationStation crashes, its output is in `~/.emulationstation/es_crash.log`
(on the data partition under `local/home/`). After three failed starts in a row, GMenu2X opens.

### Flashing

Flash to the **internal card (TF1)**: put the card in a card reader, then run

```sh
./flash.sh            # normal image
./flash.sh testrig    # test image
./flash.sh /dev/sdX   # name the card yourself instead of searching for it
```

The script finds the card, displays it, asks once for confirmation (type `ja`) and writes the
image with `sudo dd`.

On first boot the data partition is expanded to the full size of the card.

## ROMs

- Second SD card (TF2, FAT32/exFAT): folder `roms/<system>/`. Preferred if present.
- Otherwise internally under `/media/data/roms/<system>/` (fill it via USB MTP or SSH).
- BIOS files: `/media/data/bios/`

| Folder | System | Core |
|---|---|---|
| nes, fds | NES / Famicom Disk System | fceumm (nestopia installed) |
| snes | Super Nintendo | snes9x2005 (snes9x2002 installed) |
| gb, gbc | Game Boy / Color | gambatte |
| gba | Game Boy Advance | gpsp (MIPS dynarec) |
| megadrive, mastersystem, gamegear, segacd, sega32x | Sega | picodrive |
| sg-1000 | Sega SG-1000 | genesis_plus_gx |
| pcengine, pce-cd | PC Engine | mednafen_pce_fast |
| psx | PlayStation | pcsx_rearmed (Lightrec dynarec) |
| ngp, ngpc | Neo Geo Pocket | race |
| wonderswan, wonderswancolor | WonderSwan | mednafen_wswan |
| atarilynx, atari2600, atari5200, atari7800, atari800 | Atari | handy, stella2014, atari800, prosystem |
| vectrex | Vectrex | vecx |
| colecovision, msx | ColecoVision / MSX | bluemsx |
| zxspectrum, amstradcpc | ZX Spectrum / CPC | fuse, cap32 |
| fba, neogeo | Arcade (FBA 2012) | fbalpha2012 |
| mame | Arcade (MAME 2003-Plus) | mame2003_plus |
| pokemini, gameandwatch, videopac, intellivision, supervision | various | pokemini, gw, o2em, freeintv, potator |
| amiga | Commodore Amiga (put Kickstart `kick34005.A500` in `bios/`) | puae2021 |
| c64 | Commodore 64 | vice_x64 |
| pico8 | PICO-8 (`.p8` / `.p8.png` carts) | fake08 |
| doom | DOOM (WAD) | prboom |

The list of systems and cores is in
`external/board/rg350m/overlay/usr/share/rg350m/systems.tsv`. One more line there adds a new
system to EmulationStation.

**Not included:** N64, Nintendo DS, PSP, Dreamcast, Saturn. The JZ4770 is too slow for them.

## Buttons in RetroArch

Hold SELECT and press:

| Button | Function |
|---|---|
| START | quit the game and return to EmulationStation |
| X | RetroArch menu |
| R1 / L1 | save / load state |
| R2 | fast forward |

Emergency exit from any program: **Power + Select** (pwswd "kill").

## HDMI

Plug in the cable: the panel turns off and EmulationStation restarts on the HDMI output. If a
game is running, the picture switches after you return to the menu. Unplugging the cable
switches back to the panel. *Tools → HDMI - toggle auto switching* turns automatic switching off.

Limitation: sound stays on the speaker/headphones. HDMI audio is not wired up in the device
tree and has not been tested on real hardware yet.

## Layout

```
buildroot/                 OpenDingux Buildroot (unmodified)
external/                  BR2_EXTERNAL "RG350M_SYS"
  configs/rg350m_sys.fragment   additions to od_gcw0_defconfig
  configs/rg350m_sys_testrig.fragment   additions for the test image
  package/emulationstation/     + patches: optional libVLC, crash on umlauts, exit without sudo
  package/retroarch/
  package/es-theme-carbon/
  package/libretro-*/           one package per core (shared macro in external.mk)
  board/rg350m/
    overlay/                    front-end scripts, HDMI hotplug, configs
    testrig/                    USB network, SSH and self-test for the test image
    post-build.sh, post-image.sh   SD card image (genimage)
  patches/                      fixes for gcc and Mesa (etnaviv)
  host-wrappers/                gcc/g++ using an older language standard for new host compilers
build.sh                        build
flash.sh                        write the image to the SD card
sshkey.sh                       copy an SSH key to the test image
```

## License

The project's own scripts and configuration are licensed under [GPL-2.0-or-later](LICENSE), © 2026 bonbon08.
Patches under `external/` follow the license of the respective project, as do all programs in the image:
Buildroot, Linux, RetroArch, EmulationStation and the cores have their own licenses. Some cores
(snes9x, for example) may not be used commercially.
