# boox-air4c-super

Repacks the Android system of the BOOX Note Air 4C as compressed EROFS images, so that it needs about a third less space.

Start the **Build** workflow by hand. It downloads the update from BOOX, leaves out BOOX's shop app, converts the rest, compares every file with the original, and uploads `super.img` as a build artifact for 3 days.

**Do not flash this on a stock tablet.** BOOX's kernel cannot read EROFS. It needs a boot image with an `erofs.ko` module for exactly that kernel, and dm-verity turned off.
