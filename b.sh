#!/bin/bash
# usage: b.sh <srcdir> [configure args...]
. /home/claude/g3/env.sh
d=$1; shift; n=$(basename $d)
cd $d || exit 1
if [ ! -x configure ]; then (if [ -x autogen.sh ]; then NOCONFIGURE=1 ./autogen.sh; else autoreconf -fi; fi) > /tmp/claude-0/$n-ag.log 2>&1 || { autoreconf -fi >> /tmp/claude-0/$n-ag.log 2>&1; }; fi
./configure --prefix=$P --sysconfdir=$P/etc --localstatedir=/var --disable-static --disable-gtk-doc "$@" > /tmp/claude-0/$n-conf.log 2>&1 || { echo "CONF FAIL $n"; tail -4 /tmp/claude-0/$n-conf.log; exit 1; }
make -j2 INTROSPECTION_SCANNER=/opt/g3tools/g-ir-scanner LIBS="-lm -lGL $EXTRA_LIBS" > /tmp/claude-0/$n-make.log 2>&1 || { echo "MAKE FAIL $n"; grep -E "error:|Error [0-9]|undefined reference" /tmp/claude-0/$n-make.log | head -12; exit 1; }
make install INTROSPECTION_SCANNER=/opt/g3tools/g-ir-scanner > /tmp/claude-0/$n-inst.log 2>&1 || { echo "INSTALL FAIL $n"; grep -iE "error" /tmp/claude-0/$n-inst.log | head; exit 1; }
echo "OK $n"
