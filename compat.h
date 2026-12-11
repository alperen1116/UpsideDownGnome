/* GNOME 3.0 -> modern GLib compat shims */
#ifndef G3_COMPAT_H
#define G3_COMPAT_H
#define g_thread_init(x) ((void)0)
#define g_thread_supported() (1)
#endif
