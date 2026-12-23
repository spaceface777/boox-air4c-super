# boox-air4c-super

Repacks the Android system of the BOOX Note Air 4C as compressed EROFS images, so that it needs about a third less space. The result is an image of the tablet's whole LUN 4, with smaller partitions (`lun4.sfdisk`) and a large `super`.

1. Start the **Build** workflow by hand. It downloads the update from BOOX, leaves out BOOX's shop app, compares every other file with the original, and uploads `lun4.img` as a build artifact for 3 days.
2. Run `fill.sh` on Linux. It adds the partitions that only your tablet has: firmware, calibration, keys and IDs. **Never share the filled image.**

**This is not for a stock tablet.** It expects LUN 4 to already hold `super` and the small partitions of LUN 0. BOOX's kernel cannot read EROFS, so you also need your own `boot_a.img`, with an `erofs.ko` module for exactly that kernel, and a `vbmeta_a.img` with dm-verity turned off. A mistake here can leave the tablet unable to start.
