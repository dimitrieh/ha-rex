# Changelog

The app's version is the Rex release it holds. A fourth number, as in
`1.0.1.1`, marks a change to the app itself.

## 1.0.1.2

- The app's description says "Rex server" instead of "Rex terminal server".
  Nothing else changed.

## 1.0.1.1

- Home Assistant now downloads a ready-made image instead of building one on
  your device, so installing and updating takes seconds instead of minutes.
- New option **Tailscale**, on by default. Turn it off to run Rex without
  joining a tailnet.
- New option **HTTP listener without sign-in**, off by default. It lets Rex
  clients on your own network connect over plain HTTP on port 7297. Everyone
  who can reach the port gets a root shell, so read the documentation first.
- New option **Rex release channel**: `stable`, the default, or `preview` or
  `snapshot` to run a newer Rex than the one that comes with the app.
- New option **Maximum sessions**, 64 by default, as before.
- The app has an icon.
- Rex now has an
  [End User License Agreement](https://www.superlogical.com/terms). By
  installing or updating the app you accept it.

## 1.0.1

- First release. Rex 1.0.1. See
  [Rex's release notes](https://www.superlogical.com/rex/changelog#server-1.0.1).
