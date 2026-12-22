# Privileges

Anyone who can connect has a root shell inside the app's container, with the
privileges below. Treat that as full administrative control of your Home
Assistant installation.

The table sets them next to those of the
[Advanced SSH & Web Terminal](https://github.com/hassio-addons/app-ssh) app,
which gives much the same shell over SSH.

| Privilege | Rex | Advanced SSH & Web Terminal | Why Rex has it, or not |
| --- | --- | --- | --- |
| Supervisor API, with the manager role | Yes | Yes | The `ha` command: logs, restarts, updates, backups, apps, and rebooting the host. |
| Home Assistant API | Yes | Yes | Call Home Assistant itself from a session, such as to read a state or run an action. |
| Home Assistant's configuration, read and write | Yes | Yes | Edit `configuration.yaml`, automations and the rest, at `/homeassistant`. |
| The configuration of every app, read and write | Yes | Yes | Change another app's files, at `/app_configs`. |
| Local apps, read and write | Yes | Yes | Develop or install your own apps, at `/local_apps`. |
| `ssl`, `share`, `media` and `backup`, read and write | Yes | Yes | Manage certificates, shared files, media and backups. |
| A folder of its own, at `/config` | Yes | No | Holds an optional `init.lua` with your Rex settings. |
| A port on Home Assistant | Only if you open one | Yes, 22 | Rex is reached through its built-in Tailscale, so nothing listens on your network. The HTTP listener is off. Turned on, other apps on the device can reach it, and your network can once you give it a host port. |
| The host's network | No | Yes | Not needed for a shell. Without it, the app only sees its own container network. |
| A terminal in Home Assistant's sidebar | No | Yes | You connect with the Rex apps or the `rex` command. |
| Docker, when protection mode is off | No | Yes | Left out, because it amounts to root on the host. The `ha` command covers day-to-day work. |
| Extra kernel capabilities, such as `SYS_ADMIN` | No | Yes | Not needed for a shell. |
| Hardware: USB, serial, GPIO, audio, `/dev/mem` | No | Yes | Not needed for a shell. |
| The host's D-Bus | No | Yes | Not needed for a shell. |
| AppArmor | On | Off | Home Assistant's default profile stays in place. |

The Advanced SSH & Web Terminal column is read from that app's
`ssh/config.yaml` in December 2026. Rex's is `rex/config.yaml`.

The manager role and the write access to local apps go a long way: a session
can restart or remove other apps and reboot the host, and may be able to
install a local app that asks for more than this one has. Rex decides who gets
a session, as [rex/DOCS.md](../rex/DOCS.md#who-can-connect) describes, so keep
that list short.
