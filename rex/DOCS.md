# Rex

Runs a [Rex](https://www.superlogical.com/rex/docs) terminal server inside Home
Assistant. By default Rex joins your tailnet as its own device, so you reach
it from Rex on your Mac or iPhone without opening a port. It does not use the
Tailscale app.

## Security

As installed, this app exposes Rex only over your tailnet, through Rex's
built-in Tailscale. It opens no port on Home Assistant and does not use the
host's network. Do not put it behind a proxy, a port forward, or Tailscale
Funnel. Rex's
[Remote Access](https://www.superlogical.com/rex/docs/linux/remote-access)
documentation describes how Rex decides who gets in, and the risks of other
ways to reach a Rex server.

The [HTTP listener](#without-tailscale) is the exception. It is off, and has
no sign-in at all when you turn it on.

Anyone who can connect has a root shell with the access listed under
[What a session can reach](#what-a-session-can-reach). Treat that as full
administrative control of your Home Assistant installation.

## Set up

1. Your tailnet needs MagicDNS and HTTPS certificates turned on.
2. On the **Configuration** tab, choose the device name. To sign in without a
   browser, also paste a Tailscale auth key. Make it a one-time key with a
   short expiry.
3. Start the app. Without an auth key, open the **Log** tab and follow the
   `https://login.tailscale.com/...` link to sign in.
4. On your Mac, add the host:

   ```sh
   rex hosts add ha https://ha-rex.<your tailnet>.ts.net
   ```

   In the Rex apps, choose **Add Remote Host…** and enter the same address.

Clear the auth key once Rex is signed in. The login is kept in the app's data,
and while the option is set, every session can read the key.

## Options

| Option                        | Default  | What it does                                                         |
| ----------------------------- | -------- | -------------------------------------------------------------------- |
| Tailscale                     | on       | Rex joins your tailnet as its own device                             |
| Tailscale device name         | `ha-rex` | The name of the device on your tailnet, and the start of its address |
| Tailscale auth key            | empty    | Signs the device in on the first start, without a browser            |
| Tailscale tag                 | empty    | Signs the device in as a tagged device, such as `tag:homeassistant`  |
| Let in tailnet members        | off      | Lets in more than the device's owner. See below                      |
| HTTP listener without sign-in | off      | Rex also listens on port 7297, for everyone who can reach it         |
| Rex release channel           | `stable` | Which Rex release runs. See below                                    |
| Maximum sessions              | `64`     | Rex refuses new sessions beyond this number. `0` means no limit      |
| Log level                     | `info`   | How much Rex writes to the log                                       |

A change to an option applies when you restart the app. The app does not start
with both **Tailscale** and **HTTP listener without sign-in** off.

## Who can connect

Without a tag, the device belongs to the Tailscale account that signed it in,
and only that account gets in.

With a tag, such as `tag:homeassistant`, the device has no owner, so the app
only starts when **Let in tailnet members** is on as well. Rex then lets in
every tailnet member that your tailnet's ACLs allow to reach the device, so
limit access to the tag there first.

The tag only applies when the device signs in. To tag a device that is already
signed in, remove it in the Tailscale admin console, remove the app's data, and
sign in again with the tag set. Do not turn on **Let in tailnet members** for a
device that still has an owner, unless you mean to let those people in.

## Without Tailscale

Rex can also listen on a port on your own network, over plain HTTP. Rex has
no sign-in of its own there, and nothing is encrypted: everyone who can reach
the port gets a root shell with the access listed under
[What a session can reach](#what-a-session-can-reach). That includes every
device on your network, and the internet if the port is forwarded. Only use it
on a network where you trust every device.

It takes two steps to open it to your network:

1. On the **Configuration** tab, turn on **HTTP listener without sign-in**.
2. Under **Network** on the same tab, turn on **Show disabled ports**, give
   port `7297/tcp` a host port, such as `7297`, and restart the app.

After the first step alone, your network cannot reach the port, but Home
Assistant itself and the other apps on the device already can.

Then add the host on your Mac:

```sh
rex hosts add ha http://homeassistant.local:7297
```

You can use it next to Tailscale, or turn **Tailscale** off and use it alone.

## Rex release channel

On `stable`, the app runs the Rex release that came with this version of the
app. That release was built and checked together with the app.

On `preview` or `snapshot`, the app downloads the latest Rex from that channel
each time it starts, and runs it if it is newer than the one that came with
the app. A channel may hold nothing newer; the log shows which Rex started.
That needs an internet connection at start; without one, the release
in the app runs. Those releases are Superlogical's test versions and have not
been tried with this app. Going back to `stable` puts an older Rex in front of
sessions that a newer one saved, which may not restore.

## What a session can reach

Sessions run as root, with bash.

| Path              | Contents                                  |
| ----------------- | ----------------------------------------- |
| `/homeassistant`  | The Home Assistant configuration folder   |
| `/config`         | This app's own configuration folder       |
| `/app_configs`    | The configuration folders of all apps     |
| `/local_apps`     | Local apps                                |
| `/ssl`            | Certificates                              |
| `/share`          | Shared files                              |
| `/media`          | Media files                               |
| `/backup`         | Backups                                   |

The `ha` command works, with the Supervisor's manager role: `ha core restart`,
`ha apps`, `ha backups`, and so on.

## What is kept

The home directory (`/data/home`), Rex's sessions, and the Tailscale login are
kept across restarts and updates, and are part of the app's backups. A backup
of this app therefore holds the Tailscale login of the device.

A restart or update ends the programs running in your sessions. Rex restores
the sessions and their history afterwards, each with a new shell.

To configure Rex itself, put an `init.lua` in this app's configuration folder
(`/config/init.lua` in a session) and restart the app.

## Licence

Rex is proprietary software from Superlogical. It is part of the image that
Home Assistant downloads for this app. By installing the app you accept
Rex's [End User License Agreement](https://www.superlogical.com/terms). The
app itself is an unofficial project under the MIT License.

## Removing the app

Removing the app with its data removes the Tailscale login. The device stays in
your Tailscale admin console until you remove it there.
