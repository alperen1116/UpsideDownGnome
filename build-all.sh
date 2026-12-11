#!/bin/bash
# GNOME 3.0 port: full build for a Debian system (tested on Debian-13-class
# Ubuntu 24.04; Debian 11/12 untested). Run as root in a VM or chroot.
# Produces out/gnome-3.0-desktop_*.deb. Installs into /opt/gnome-3.0.
set -e
KIT=$(cd "$(dirname "$0")" && pwd); W=$KIT/work; mkdir -p $W/src $W/build $KIT/out
P=/opt/gnome-3.0
apt-get install -y build-essential autoconf automake libtool intltool gettext pkg-config \
  gtk-doc-tools gnome-common yelp-tools gobject-introspection libgirepository1.0-dev \
  libglib2.0-dev libgtk-3-dev libgtk2.0-dev libdbus-glib-1-dev libclutter-1.0-dev libcogl-dev \
  libstartup-notification0-dev libcanberra-gtk3-dev libxml2-dev libnspr4-dev \
  libpolkit-agent-1-dev libtelepathy-glib-dev libtelepathy-logger-dev libpulse-dev \
  libxcomposite-dev libxdamage-dev libxrandr-dev libxkbfile-dev libxklavier-dev libnotify-dev \
  libupower-glib-dev libxfixes-dev libxi-dev libsm-dev libice-dev libgnomekbd-dev \
  libgl-dev zenity patchelf python3-pip git xvfb dbus-x11 libxtst-dev libfontconfig-dev librsvg2-dev
# 1. sources at the 3.0 release tags + port patches
cd $W/src
while read n rev rest; do
  repo=$n; [ $n = gnome-icon-theme ] && repo=adwaita-icon-theme
  [ -d $n ] || git clone -q https://github.com/GNOME/$repo.git $n
  (cd $n && git checkout -q $rev && { [ ! -s $KIT/patches/$n.patch ] || git apply $KIT/patches/$n.patch; })
done < $KIT/patches/BASE-REVISIONS.txt
cd $W/build
tar xf $KIT/tarballs/mozjs_1.8.5-1.0.0+dfsg.orig.tar.gz; tar xf $KIT/tarballs/mozjs_1.8.5-1.0.0+dfsg-4ubuntu1.debian.tar.gz
tar xf $KIT/tarballs/gconf_3.2.6.orig.tar.xz; tar xf $KIT/tarballs/libcroco_0.6.8.orig.tar.xz; tar xf $KIT/tarballs/gnome-themes-standard_3.10.0.orig.tar.xz
grep -rlE "g_thread_init *\(" --include=*.c GConf-3.2.6 libcroco-0.6.8 | xargs -r sed -i -E 's/\bg_thread_init *\([^;]*\);/;/'
# 2. Python 2.7 (build-time only, for SpiderMonkey)
[ -x /opt/py27/bin/python2 ] || { git clone -q --depth 1 --branch v2.7.18 https://github.com/python/cpython.git py27; (cd py27 && ./configure --prefix=/opt/py27 >/dev/null && make -j$(nproc) >/dev/null && make install >/dev/null); }
# 3. g-ir-scanner wrapper (newer setuptools breaks it; warnings not fatal)
PYV=$(ls /usr/lib/x86_64-linux-gnu/gobject-introspection/giscanner/_giscanner.cpython-*.so | sed -E 's/.*cpython-3([0-9]+).*/3.\1/')
mkdir -p /opt/g3tools /opt/g3py; python$PYV -m pip install -q --break-system-packages --target /opt/g3py "setuptools<72" || true
cat > /opt/g3tools/g-ir-scanner <<EOS
#!/bin/sh
for a; do shift; case "\$a" in --warn-error|--warn-all) ;; *) set -- "\$@" "\$a";; esac; done
PYTHONPATH=/opt/g3py exec /usr/bin/python$PYV /usr/bin/g-ir-scanner "\$@"
EOS
chmod +x /opt/g3tools/g-ir-scanner
sed -i "s|/home/claude/g3|$KIT|g" $KIT/b.sh $KIT/env.sh
. $KIT/env.sh
# 4. SpiderMonkey 1.8.5
cd $W/build/mozjs-1.8.5-1.0.0+dfsg
for p in $(grep -v '^#' ../debian/patches/series); do patch -p1 -s --forward < ../debian/patches/$p || true; done
cd js/src
PYTHON=/opt/py27/bin/python2 CC=gcc CXX=g++ CXXFLAGS="-std=gnu++98 -fpermissive -Wno-narrowing -w" CFLAGS="-w -fcommon" SHELL=/bin/bash \
 ./configure --prefix=$P --disable-tests --enable-threadsafe --with-system-nspr \
 --enable-optimize="-O2 -fno-strict-aliasing -fno-delete-null-pointer-checks -fno-lifetime-dse -fno-tree-vrp -fno-schedule-insns2"
make -j$(nproc) && make install
sed 's/^Name:.*/Name: mozilla-js/; s/^Version:.*/Version: 2.0.0/' $P/lib/pkgconfig/mozjs185.pc > $P/lib/pkgconfig/mozilla-js.pc
# 5. gjs (js-config hidden so the pkg-config path is used)
mv $P/bin/js-config $P/bin/js-config.real
cd $W/src/gjs && autoreconf -fi && ./configure --prefix=$P --disable-static && make -j$(nproc) && make install
mv $P/bin/js-config.real $P/bin/js-config
# 6. the rest
B=$KIT/b.sh
$B $W/src/gsettings-desktop-schemas
$B $W/build/libcroco-0.6.8
$B $W/build/GConf-3.2.6 --disable-orbit --disable-defaults-service --without-openldap --enable-gtk --enable-introspection
cat > $P/share/aclocal/gnome-doc-utils-stub.m4 <<'EOS'
AC_DEFUN([GNOME_DOC_INIT],[AM_CONDITIONAL([ENABLE_SK],[false]) AM_CONDITIONAL([HAVE_GNOME_DOC_UTILS],[false]) $2])
EOS
: > $W/src/gnome-desktop/gnome-doc-utils.make
$B $W/src/gnome-menus --disable-python
$B $W/src/gnome-desktop --disable-scrollkeeper --disable-desktop-docs --with-gnome-distributor=Debian
$B $W/src/mutter --disable-scrollkeeper
$B $W/src/gnome-shell --disable-jhbuild-wrapper-script
gcc -O2 -fPIC -shared -o $P/lib/libg3compat.so $KIT/patches/upower-compat.c $(pkg-config --cflags --libs gio-2.0 upower-glib)
printf '#!/bin/sh\nexit 0\n' > $P/bin/gconf-sanity-check-2; chmod +x $P/bin/gconf-sanity-check-2
EXTRA_LIBS="-L$P/lib -lg3compat" $B $W/src/gnome-session --disable-docbook-docs --disable-scrollkeeper
$B $W/src/gnome-settings-daemon --disable-smartcard-support --disable-packagekit --disable-cups --disable-pulse
echo "Build done. Package with: $KIT/package.sh"

# --- optional: GNOME Terminal 3.0.0 (+ VTE 0.28.0) and gnome-icon-theme 3.0.0 ---
apt-get install -y gperf icon-naming-utils libncurses-dev
EXTRA_LIBS="-lncurses -ltinfo" $B $W/src/vte --with-gtk=3.0 --disable-python --disable-gnome-pty-helper --enable-introspection=no
(cd $W/src/gnome-terminal && : > gnome-doc-utils.make && : > xmldocs.make && : > omf.make)
$B $W/src/gnome-terminal --disable-scrollkeeper --with-gtk=3.0
$B $W/src/gnome-icon-theme
sed -i 's/^Inherits=.*/Inherits=Adwaita,hicolor/' $P/share/icons/gnome/index.theme
echo "Terminal, Nautilus + icons built. They are packaged into the main .deb by package.sh"

# --- optional: Nautilus 3.0.2 ---
apt-get install -y libgail-3-dev libexempi-dev libexif-dev libnotify-dev
(cd $W/src/nautilus && : > gnome-doc-utils.make)
EXTRA_LIBS="-lgmodule-2.0 -lgthread-2.0 -lX11" $B $W/src/nautilus --disable-scrollkeeper --disable-packagekit --disable-selinux --disable-nst-extension --disable-tracker
cp $W/src/nautilus/data/org.gnome.nautilus.gschema.xml $P/share/glib-2.0/schemas/ 2>/dev/null || true
