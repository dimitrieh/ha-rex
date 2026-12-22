# Rex for Home Assistant

<img src="rex/icon.png" width="96" alt="">

A Home Assistant app (add-on) that makes your Home Assistant a host in
[Rex](https://www.superlogical.com/rex/), the terminal from Superlogical. Your
sessions run on Home Assistant, next to those on your other machines, and stay
open when you disconnect.

**New to Rex?** Start at
[superlogical.com/rex](https://www.superlogical.com/rex/) to see what it is and
to get it. This app is only of use once you have Rex on the device you connect
from.

In a session you are root, with Home Assistant's configuration at
`/homeassistant` and the `ha` command at hand. Anyone who can connect has full
administrative control of your Home Assistant installation:
[docs/privileges.md](docs/privileges.md) lists what the app may do.

This is an unofficial project. It is not made or supported by Superlogical,
the makers of Rex, or by the Home Assistant project.

## What you need

- A Home Assistant installation that has apps, on aarch64 or amd64.
- Rex on the device you connect from.
- A tailnet with MagicDNS and HTTPS certificates turned on. Tailscale is the
  default and the recommended way in. The app can instead listen on a port on
  your own network, without sign-in.

## Install

[![Open your Home Assistant instance and show the add app repository dialog with a specific repository URL pre-filled.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fdimitrieh%2Fha-rex)

Or by hand: in Home Assistant, go to **Settings > Apps**, select **Install
app**, open **Repositories** in the top-right menu, and add
`https://github.com/dimitrieh/ha-rex`. Rex then appears in the app store.

Then start the app, sign it in to your tailnet with the link in its log, and
add `https://ha-rex.<your tailnet>.ts.net` as a host in Rex.
[rex/DOCS.md](rex/DOCS.md) has the steps, the options and what to know about
security. Home Assistant shows the same page on the app's **Documentation**
tab.

Rex is proprietary software, licensed under Superlogical's
[End User License Agreement](https://www.superlogical.com/terms). The app's
image holds Rex, so by installing the app you accept that agreement.

## More

- [rex/CHANGELOG.md](rex/CHANGELOG.md): what changed in each version.
- [docs/privileges.md](docs/privileges.md): what the app may do, next to the
  Advanced SSH & Web Terminal app.
- [docs/maintaining.md](docs/maintaining.md): how releases and images are
  made, where Rex comes from, and how to test the image.

## License

The files in this repository are under the [MIT License](LICENSE). Rex itself
is not part of this repository and is not covered by that license. It is under
Superlogical's
[End User License Agreement](https://www.superlogical.com/terms).

`rex/icon.png` and `rex/logo.png` are Rex's icon, from Superlogical's press
kit. The icon and the name Rex belong to Superlogical. They are used here to
show which product the app runs.
