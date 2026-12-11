/* UPower 0.99+ removed suspend/hibernate API; route through systemd-logind */
#include <glib.h>
#include <gio/gio.h>
#include <upower.h>

static gboolean
logind_can (const char *method)
{
        GDBusConnection *bus = g_bus_get_sync (G_BUS_TYPE_SYSTEM, NULL, NULL);
        GVariant *r;
        const char *s = "no";
        gboolean ok = FALSE;
        if (bus == NULL) return FALSE;
        r = g_dbus_connection_call_sync (bus, "org.freedesktop.login1", "/org/freedesktop/login1",
                "org.freedesktop.login1.Manager", method, NULL, G_VARIANT_TYPE ("(s)"),
                G_DBUS_CALL_FLAGS_NONE, -1, NULL, NULL);
        if (r) { g_variant_get (r, "(&s)", &s); ok = g_strcmp0 (s, "yes") == 0 || g_strcmp0 (s, "challenge") == 0; g_variant_unref (r); }
        g_object_unref (bus);
        return ok;
}

static gboolean
logind_do (const char *method, GError **error)
{
        GDBusConnection *bus = g_bus_get_sync (G_BUS_TYPE_SYSTEM, NULL, error);
        GVariant *r;
        if (bus == NULL) return FALSE;
        r = g_dbus_connection_call_sync (bus, "org.freedesktop.login1", "/org/freedesktop/login1",
                "org.freedesktop.login1.Manager", method, g_variant_new ("(b)", TRUE), NULL,
                G_DBUS_CALL_FLAGS_NONE, -1, NULL, error);
        g_object_unref (bus);
        if (r) g_variant_unref (r);
        return r != NULL;
}

gboolean up_client_get_can_suspend (UpClient *c) { return logind_can ("CanSuspend"); }
gboolean up_client_get_can_hibernate (UpClient *c) { return logind_can ("CanHibernate"); }
gboolean up_client_suspend_sync (UpClient *c, GCancellable *x, GError **e) { return logind_do ("Suspend", e); }
gboolean up_client_hibernate_sync (UpClient *c, GCancellable *x, GError **e) { return logind_do ("Hibernate", e); }

/* exported helpers for gnome-session's ConsoleKit replacement */
gboolean g3_logind_can (const char *m) { return logind_can (m); }
gboolean g3_logind_do (const char *m, GError **e) { return logind_do (m, e); }
