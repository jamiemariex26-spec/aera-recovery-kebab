# AERA Recovery – OnePlus 8T (kebab) port kit (UNOFFICIAL, UNTESTED)

Ports AERA Recovery (https://github.com/AERA-Recovery) from its OnePlus 8 Pro (instantnoodlep) tree to the 8T.
Same SM8250 platform, SDX55 modem, OxygenOS 13 kernel and A/B recovery partition – the main differences are
the screen (1080x2400 vs 1440x3168), model names, and possibly the display/touch DTBO.

## Build in the cloud (no PC setup)
1. Create a new GitHub repo and upload everything in this folder (keep `.github/workflows`).
2. Repo → Actions → "Build AERA Recovery for OnePlus 8T" → Run workflow.
3. Takes ~2–5 hours. Result: Releases → `AERA-…kebab….img` + SHA256SUMS.txt.
   If it fails with "No space left on device", the source outgrew GitHub's free runner – build on a Linux PC
   with 150 GB free instead: `repo init/sync` per the AERA manifest README, then `./port_kebab.sh <src>` and
   `lunch twrp_kebab-bp2a-eng && mka adbd recoveryimage`.

## Test safely (Kebab ROM Studio → "Recovery: Try (temporary)")
`fastboot boot AERA-....img` – runs once, nothing is written. Check in this order:
display → touch → ADB → slot → decryption (enter PIN) → MTP → fastbootd → sideload → Wi-Fi → audio.
Only then use "Recovery: Install" (flashes recovery_a and recovery_b).

## Expected first-build status
Likely working: flashing, backup/restore, file manager, wipe/format, ADB, fastbootd, plugins, root manager.
Needs checking on the 8T: touch (different panel than 8 Pro), decryption, Wi-Fi, audio, fingerprint, mobile data.

## Device-specific correctness

The port sets the 8T codename (`kebab`), 1080x2400 resolution, 450 density, KB2001/KB2002/KB2003/KB2005/KB2007
model identifiers, and OnePlus 8T product identity. The first build retains the 8 Pro recovery tree's prebuilt
OxygenOS kernel until 8T-specific `dtb.img` and `dtbo.img` overrides are supplied in `overlay/`. Do not flash
until a temporary `fastboot boot` test passes display, touch and decryption.

## Dual ROM / A-B slots

The recovery uses AERA's existing **Reboot → Active Boot Slot** controls as the dual-ROM option. It can display
the active slot and mark slot A or B active; it does not install a second ROM, create separate userdata, or
make two arbitrary ROMs compatible. Both slots share userdata, so switching ROMs can cause app-data or
encryption incompatibilities. Only switch to a slot containing a complete, compatible system, and keep a
working backup/restore path. The switch confirmation warns about the risk and requires acknowledgement.
