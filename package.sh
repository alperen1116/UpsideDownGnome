#!/bin/bash
# Turn the /opt/gnome-3.0 build into an installable .deb
set -e
KIT=$(cd "$(dirname "$0")" && pwd); W=$KIT/work; P=/opt/gnome-3.0
. $KIT/env.sh
# GConf defaults that mutter 3.0 expects (metacity keys)
S=xml:readwrite:$P/etc/gconf/gconf.xml.defaults
g(){ gconftool-2 --direct --config-source=$S --type "$1" --set "$2" "$3"; }
g int /apps/metacity/general/num_workspaces 4; g int /desktop/gnome/peripherals/mouse/cursor_size 24
g string /apps/metacity/general/theme Adwaita; g string /apps/metacity/general/button_layout ":close"
g string /apps/metacity/general/titlebar_font "Cantarell Bold 11"; g bool /apps/metacity/general/titlebar_uses_system_font false
g string /apps/metacity/general/focus_mode click; g string /apps/metacity/general/action_double_click_titlebar toggle_maximize
g bool /apps/metacity/general/compositing_manager true
# window theme (metacity v2 format) and wallpaper
T=$W/build/gnome-themes-standard-3.10.0/themes
for t in Adwaita HighContrast; do mkdir -p $P/share/themes/$t; cp -r $T/$t/metacity-1 $P/share/themes/$t/; rm -f $P/share/themes/$t/metacity-1/metacity-theme-3.xml; done
mkdir -p $P/share/backgrounds; cp $T/Adwaita/backgrounds/bright-day.jpg $P/share/backgrounds/gnome-3.0.jpg
# session tweaks
sed -i '/^FallbackSession=/d; /^IsRunnableHelper=/d' $P/share/gnome-session/sessions/gnome.session
install -m755 $KIT/packaging/gnome-3.0-session $P/bin/; install -m755 $KIT/packaging/g3-merge-schemas $P/libexec/
# 3.0 schemas kept aside; merged with system schemas at install time
mkdir -p $P/share/gnome-3.0-schemas
cp $P/share/glib-2.0/schemas/*.gschema.xml $W/src/gnome-settings-daemon/data/org.gnome.settings-daemon.enums.xml \
   $W/src/gsettings-desktop-schemas/schemas/org.gnome.desktop.enums.xml $KIT/packaging/90-gnome-3.0-debian.gschema.override \
   /usr/share/glib-2.0/schemas/org.gnome.libgnomekbd*.gschema.xml $P/share/gnome-3.0-schemas/
# bundle libraries that newer/older Debian releases may lack
B=$P/lib/bundled; mkdir -p $B
for pkg in $(dpkg -l | awk '/^ii/{print $2}' | grep -E '^(libclutter-1.0-0|libcogl20|libcogl-pango20|libcogl-path20|libtelepathy-glib0|libtelepathy-logger3|libgnomekbd8|libdbus-glib-1-2|libcanberra-gtk3-0)' | cut -d: -f1); do
  dpkg -L $pkg | grep -E '\.so[.0-9]*$' | xargs -r -I{} cp -a {} $B/; done
for t in Clutter-1.0 ClutterX11-1.0 ClutterGdk-1.0 Cogl-1.0 CoglPango-1.0 Cogl-2.0 CoglPango-2.0 TelepathyGLib-0.12 TelepathyLogger-0.2 Gkbd-3.0 Xkl-1.0; do
  cp /usr/lib/x86_64-linux-gnu/girepository-1.0/$t.typelib $P/lib/girepository-1.0/ 2>/dev/null || true; done
# RPATH so nothing needs LD_LIBRARY_PATH
for f in $(find $P -type f | xargs file | grep ELF | cut -d: -f1); do
  patchelf --set-rpath $P/lib:$P/lib/bundled:$P/lib/gnome-shell:$P/lib/mutter "$f" 2>/dev/null || true; done
# terminal/icon overrides (only if built)
[ -x $P/bin/gnome-terminal ] && printf "[org.gnome.shell]\nfavorite-apps=['firefox-esr.desktop', 'org.gnome.Nautilus.desktop', 'gnome-terminal.desktop', 'libreoffice-writer.desktop', 'yelp.desktop']\n" > $P/share/gnome-3.0-schemas/96-gnome-3.0-terminal.gschema.override
[ -x $P/bin/nautilus ] && printf "[org.gnome.shell]\nfavorite-apps=['firefox-esr.desktop', 'nautilus.desktop', 'gnome-terminal.desktop', 'libreoffice-writer.desktop', 'yelp.desktop']\n" > $P/share/gnome-3.0-schemas/97-gnome-3.0-nautilus.gschema.override
[ -d $P/share/icons/gnome ] && printf "[org.gnome.desktop.interface]\nicon-theme='gnome'\n" > $P/share/gnome-3.0-schemas/95-gnome-3.0-icon-theme.gschema.override
[ -f $P/etc/gconf/schemas/gnome-terminal.schemas ] && { GCONF_CONFIG_SOURCE=$S gconftool-2 --makefile-install-rule $P/etc/gconf/schemas/gnome-terminal.schemas >/dev/null; g bool /apps/gnome-terminal/profiles/Default/use_theme_colors false; g string /apps/gnome-terminal/profiles/Default/foreground_color "#000000000000"; g string /apps/gnome-terminal/profiles/Default/background_color "#FFFFFFFFFFFF"; }
# stage
R=$W/pkgroot; rm -rf $R; mkdir -p $R/opt; cp -a $P $R/opt/
cp -r $KIT/packaging/DEBIAN $KIT/packaging/usr $R/
cd $R/opt/gnome-3.0
rm -rf include lib/pkgconfig share/pkgconfig share/aclocal share/gtk-doc share/gir-1.0 share/man share/doc share/devhelp share/glib-2.0/schemas
find . \( -name '*.la' -o -name '*.a' -o -name '*.gir' \) -delete
rm -f bin/js-config bin/gconf-sanity-check-2
find . -type f | xargs file | grep 'ELF.*not stripped' | cut -d: -f1 | xargs -r strip --strip-unneeded
GLIBC=$(dpkg-query -W -f='${Version}' libc6 | cut -d- -f1)
sed -i "s/libc6 (>= [0-9.]*)/libc6 (>= $GLIBC)/; s/^Installed-Size:.*/Installed-Size: $(du -sk $R --exclude=DEBIAN | cut -f1)/" $R/DEBIAN/control
. /etc/os-release; sed -i "s/^Version: .*/Version: 3.0.2-2~g3deb${VERSION_ID%%.*}/" $R/DEBIAN/control
# Debian 11/12 predate the t64 library renames
[ "${VERSION_ID%%.*}" -lt 13 ] 2>/dev/null && sed -i 's/t64//g' $R/DEBIAN/control
dpkg-deb --root-owner-group -Zxz -b $R $KIT/out/
