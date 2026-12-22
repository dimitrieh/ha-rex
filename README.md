# Rex for Home Assistant

A Home Assistant app (add-on) that runs a [Rex](https://www.superlogical.com/rex/docs)
terminal server and puts it on your tailnet as its own device. See
[rex/DOCS.md](rex/DOCS.md) for what it does and how to set it up.

It gives you much the same as the
[Advanced SSH & Web Terminal](https://github.com/hassio-addons/app-ssh) app: a
root shell in which you edit Home Assistant's configuration and run the `ha`
command. You reach it with Rex over your tailnet where that app uses SSH, and
your sessions stay open on Home Assistant when you disconnect. See
[Privileges](#privileges) for what it may do, and how that compares.

This is an unofficial project. It is not made or supported by Superlogical,
the makers of Rex, or by the Home Assistant project.

## Install

[![Open your Home Assistant instance and show the add app repository dialog with a specific repository URL pre-filled.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fdimitrieh%2Fha-rex)

Or by hand: in Home Assistant, go to **Settings > Apps**, select **Install
app**, open **Repositories** in the top-right menu, and add
`https://github.com/dimitrieh/ha-rex`. Rex then appears in the app store.

Home Assistant builds the image on the device, which takes a few minutes on
install and on each update. The build downloads Rex from Superlogical's own
package repository.

Rex is proprietary software, licensed under Superlogical's
[End User License Agreement](https://www.superlogical.com/terms). Installing
the app downloads Rex to your device, and by doing so you accept that
agreement.

## Privileges

Anyone who can connect has a root shell inside the app's container, with the
privileges below. Treat that as full administrative control of your Home
Assistant installation.

| Privilege | Rex | Advanced SSH & Web Terminal | Why Rex has it, or not |
| --- | --- | --- | --- |
| Supervisor API, with the manager role | Yes | Yes | The `ha` command: logs, restarts, updates, backups, apps, and rebooting the host. |
| Home Assistant API | Yes | Yes | Call Home Assistant itself from a session, such as to read a state or run an action. |
| Home Assistant's configuration, read and write | Yes | Yes | Edit `configuration.yaml`, automations and the rest, at `/homeassistant`. |
| The configuration of every app, read and write | Yes | Yes | Change another app's files, at `/app_configs`. |
| Local apps, read and write | Yes | Yes | Develop or install your own apps, at `/local_apps`. |
| `ssl`, `share`, `media` and `backup`, read and write | Yes | Yes | Manage certificates, shared files, media and backups. |
| A folder of its own, at `/config` | Yes | No | Holds an optional `init.lua` with your Rex settings. |
| A port on Home Assistant | No | Yes, 22 | Rex is reached through its built-in Tailscale, so nothing listens on your network. |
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
a session, as [rex/DOCS.md](rex/DOCS.md#who-can-connect) describes, so keep
that list short.

## Releases

`.github/workflows/release.yaml` runs once a day, on a change to the app, and
on demand. Each run:

1. Lints the repository.
2. Asks Rex's apk repository for its latest release, with
   `scripts/update-rex.sh`. A newer release raises `REX_VERSION` in
   `rex/Dockerfile` and `version` in `rex/config.yaml`.
3. Builds the image for each architecture as a test, and checks that it holds
   that Rex version. A daily run with nothing new only builds on Mondays.
4. Commits the new version. Home Assistant then shows the update.
5. Creates a GitHub release for the version, such as `v1.0.2`, if it has none.

The image holds exactly the Rex version in `rex/Dockerfile`. Rex's apk
repository only lists its latest release, so from a new Rex release until the
workflow has committed it, usually within a day, a new install or a rebuild
fails. An installed app keeps running.

The app's version is the Rex version it holds, such as `1.0.2`. To release a
change to the app itself, raise `version` in `rex/config.yaml` by hand to the
next revision, such as from `1.0.2` to `1.0.2.1`, and push. Home Assistant only
rebuilds when the version changes, so the script never lowers the version:
when Rex re-releases a package (`1.0.2-r1`), it writes the next revision too.

### Prebuilt images

The workflow can also publish the images it builds, so that Home Assistant
downloads them instead of building. That is off for now. Publishing an image
redistributes Rex, which is proprietary. Rex's
[EULA](https://www.superlogical.com/terms), published in December 2026, lets
you download and run Rex on your own devices, and forbids distributing it to
others "for any commercial purposes or gains". So an image has to stay free
of charge, and must keep Rex's own notices.

To turn it on, add an `image` line to `rex/config.yaml`, as the comment there
shows. The package on ghcr.io starts out private: make it public once, under
the package's settings on GitHub, or Home Assistant cannot download it.

### Other dependencies

Dependabot (`.github/dependabot.yml`) opens a pull request when the Alpine
base image or one of the actions in the workflows has a newer version. Every
pull request gets a test build of the image. The Alpine packages in the image are not pinned, so every
build gets the current ones. The Home Assistant CLI is pinned by checksum in
`rex/Dockerfile` and raised by hand.

A merged pull request only reaches Home Assistant with a new version: at the
next Rex release, or sooner when you raise `version` in `rex/config.yaml` by
hand.

### Where Rex comes from

Rex is installed from `https://pkgs.superlogical.com/rex/apk/stable`, the
repository that Rex's own install script and
[installation page](https://www.superlogical.com/rex/docs/linux/installation)
use. apk only installs a package that is signed with the RSA-4096 key in
`rex/keys/`, so a package from anywhere else, or signed with another key, fails
the build. The build also checks that key file against the SHA-256 that Rex
publishes on its
[post-quantum page](https://www.superlogical.com/rex/docs/security/post-quantum#alpine-and-freebsd).

## Test

The image builds and runs with plain Docker:

```sh
docker build -t local/rex rex
docker volume create rexdata
docker run --rm -i -v rexdata:/data alpine sh -c 'cat > /data/options.json' <<'EOF'
{"hostname": "ha-rex-test", "auth_key": "", "tag": "", "allow_tailnet_members": false, "log_level": "info"}
EOF
docker run -d --init --name rex -v rexdata:/data local/rex
docker exec -e HOME=/data/home rex rex server status
```

## License

The files in this repository are under the [MIT License](LICENSE). Rex itself
is not part of this repository and is not covered by that license. It is under
Superlogical's
[End User License Agreement](https://www.superlogical.com/terms).
