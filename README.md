# GNOME 3.0 → Debian port: source and build kit

This kit contains the source code (as required by the GPL) and patches for the pre-built `.deb` package. It can also be used to compile the package yourself on a machine running Debian 11 or 12.

## On which systems does the pre-built `.deb` work?
The `gnome-3.0-desktop_3.0.2-2~g3deb13_amd64.deb` file was compiled using glibc 2.39. Therefore, it works on **Debian 13 (trixie) and later versions**. It cannot be installed on Debian 11 or 12 because they use an older version of glibc. For those systems, you must compile your own `.deb` package by following the steps below.

## Building for Debian 11 / 12 (as root, in a virtual machine or chroot)
    sudo apt install git
    sudo ./build-all.sh     # ~1–2 hours; fetches GNOME 3.0 source code from GitHub
    sudo ./package.sh       # Generates a `.deb` file in the `out/` directory
    sudo apt install ./out/gnome-3.0-desktop_*.deb

Note: This kit was tested on a system equivalent to Debian 13 (Ubuntu 24.04). It has not been tested on Debian 11/12; if you encounter an error at any stage, please provide the last 20–30 lines of the output where the error occurred. ## Content
- `patches/` – port patches for each GNOME component and the underlying git versions
- `tarballs/` – source code for SpiderMonkey 1.8.5, GConf 3.2.6, and libcroco 0.6.8, plus the theme
- `packaging/` – session launcher, GSettings integrator, and DEBIAN files
- `b.sh`, `env.sh` – build helper scripts
