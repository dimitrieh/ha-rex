# Maintaining the app

## Releases

`.github/workflows/release.yaml` runs once a day, on a change to the app, and
on demand. Each run:

1. Lints the repository.
2. Asks Rex's apk repository for its latest release, with
   `scripts/update-rex.sh`. A newer release raises `REX_VERSION` in
   `rex/Dockerfile` and `version` in `rex/config.yaml`.
3. Builds the image for each architecture, if that version has no image yet,
   and checks that it holds that Rex version. Then it publishes the image to
   `ghcr.io/dimitrieh/ha-rex`.
4. Commits the new version, with a section for it in `rex/CHANGELOG.md`. Home
   Assistant then shows the update.
5. Creates a GitHub release for the version, such as `v1.0.2`, if it has none.

The image holds exactly the Rex version in `rex/Dockerfile`. For a new Rex
release, the image is published before the version is committed, so Home
Assistant does not offer that update before it can download it.

The app's version is the Rex version it holds, such as `1.0.2`. To release a
change to the app itself, raise `version` in `rex/config.yaml` by hand to the
next revision, such as from `1.0.2` to `1.0.2.1`, add a section for it to
`rex/CHANGELOG.md`, and push. For the few minutes until the workflow has
published that image, Home Assistant offers an update that fails to download.
Home Assistant only downloads an image when the version changes, so the script
never lowers the version: when Rex re-releases a package (`1.0.2-r1`), it
writes the next revision too.

## Prebuilt images

The `image` line in `rex/config.yaml` makes the workflow publish the images it
builds, and makes Home Assistant download them instead of building. Publishing
an image redistributes Rex, which is proprietary. Rex's
[EULA](https://www.superlogical.com/terms), published in December 2026,
forbids distributing Rex to others "for any commercial purposes or gains". So
the images have to stay free of charge, and they hold Rex as Superlogical
packaged it, with its own notices.

Without the `image` line, Home Assistant builds the Dockerfile on the device,
which takes a few minutes, and the workflow only builds as a test.

The package on ghcr.io has to be public, or Home Assistant cannot download
it. If a new package comes out private, make it public once, under the
package's settings on GitHub. If the registry cannot say whether an image
exists, which happens before the first one is published, run the workflow by
hand with **first_publish** on.

With the `image` line, the workflow only builds a version that has no image
yet. So a build that broke without a new Rex release, such as through a
renamed Alpine package, only shows at the next release or pull request.

## Other dependencies

Dependabot (`.github/dependabot.yml`) opens a pull request when the Alpine
base image or one of the actions in the workflows has a newer version. Every
pull request gets a test build of the image. The Alpine packages in the image
are not pinned, so every build gets the current ones. The Home Assistant CLI
is pinned by checksum in `rex/Dockerfile` and raised by hand.

A merged pull request only reaches Home Assistant with a new version: at the
next Rex release, or sooner when you raise `version` in `rex/config.yaml` by
hand.

## Where Rex comes from

Rex is installed from `https://pkgs.superlogical.com/rex/apk/stable`, the
repository that Rex's own install script and
[installation page](https://www.superlogical.com/rex/docs/linux/installation)
use. apk only installs a package that is signed with the RSA-4096 key in
`rex/keys/`, so a package from anywhere else, or signed with another key, fails
the build. The build also checks that key file against the SHA-256 that Rex
publishes on its
[post-quantum page](https://www.superlogical.com/rex/docs/security/post-quantum#alpine-and-freebsd).

With the option **Rex release channel** on `preview` or `snapshot`, the app
installs the latest Rex from that channel of the same repository each time it
starts, if it is newer than the one in the image. apk checks it against the
same key. The release workflow has not built or checked those releases.

## Test

The image builds and runs with plain Docker:

```sh
docker build -t local/rex rex
docker volume create rexdata
docker run --rm -i -v rexdata:/data alpine sh -c 'cat > /data/options.json' <<'EOF'
{"tailscale": true, "hostname": "ha-rex-test", "auth_key": "", "tag": "", "allow_tailnet_members": false, "http_listener": false, "channel": "stable", "max_sessions": 64, "log_level": "info"}
EOF
docker run -d --init --name rex -v rexdata:/data local/rex
docker exec -e HOME=/data/home rex rex server status
```
