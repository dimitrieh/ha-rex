#!/bin/sh
# Starts the Rex server: as its own Tailscale device, on a plain HTTP port, or
# both.
#
# Everything that has to survive an update lives in /data: Rex's state (sessions
# and the Tailscale login) in /data/rex, and root's home in /data/home.
set -eu

OPTIONS=/data/options.json
REX_REPO=https://pkgs.superlogical.com/rex/apk
HTTP_PORT=7297

# option KEY prints the option's value, or nothing when it is not set. It does
# not use jq's "//", which would also drop a value of false.
option() {
	jq -r --arg key "$1" 'if .[$key] == null then empty else .[$key] end' "$OPTIONS"
}

tailscale="$(option tailscale)"
hostname="$(option hostname)"
tag="$(option tag)"
auth_key="$(option auth_key)"
allow_members="$(option allow_tailnet_members)"
http_listener="$(option http_listener)"
channel="$(option channel)"
max_sessions="$(option max_sessions)"
log_level="$(option log_level)"

export HOME=/data/home
export SHELL=/bin/bash
mkdir -p /data/home /data/rex
chmod 0700 /data/home /data/rex
cd /data/home

# Tailscale is on unless the option says otherwise, so that an installation
# from before the option existed keeps working.
if [ "$tailscale" != "false" ]; then
	tailscale=true
fi

if [ "$tailscale" != "true" ] && [ "$http_listener" != "true" ]; then
	echo "Both 'Tailscale' and 'HTTP listener without sign-in' are off, so nothing could connect." >&2
	echo "Turn one of them on." >&2
	exit 1
fi

# A tagged device has no owner, so Rex refuses a tag unless tailnet members are
# let in. Checked before anything is downloaded.
if [ "$tailscale" = "true" ] && [ -n "$tag" ] && [ "$allow_members" != "true" ]; then
	echo "A tag is set, but 'Let in tailnet members' is off." >&2
	echo "A tagged device has no owner, so Rex would let nobody in. Turn the option on, or clear the tag." >&2
	exit 1
fi

# The image holds a stable Rex release. With another channel, this start
# replaces it with that channel's latest release, if that is newer. A stopped
# app loses the change, so it happens on every start. When the download fails,
# the Rex in the image runs instead.
case "${channel:-stable}" in
	stable) ;;
	preview | snapshot)
		echo "Looking for a newer Rex on the $channel channel..."
		echo "$REX_REPO/$channel" > /etc/apk/repositories.d/rex.list
		if ! apk add --no-cache --upgrade rex; then
			echo "Could not install Rex from the $channel channel. Running the release in the image." >&2
		fi
		;;
	*)
		echo "Unknown channel '$channel'." >&2
		exit 1
		;;
esac

echo "Starting $(rex version | head -n 1)"

set -- rex server run \
	--state-dir /data/rex \
	--max-sessions "${max_sessions:-64}" \
	--log-level "${log_level:-info}"

# Rex's own config file, if the user put one in the app's config folder.
if [ -f /config/init.lua ]; then
	set -- "$@" --config /config/init.lua
fi

# Rex has no sign-in of its own on this listener: every connection that reaches
# the port gets a root shell. Other containers on the device, such as Home
# Assistant itself and other apps, can reach it as soon as it is on. The
# network can only reach it once the port has a host port on the app's Network
# settings.
if [ "$http_listener" = "true" ]; then
	echo "WARNING: the HTTP listener on port $HTTP_PORT is on. It has no sign-in:"
	echo "WARNING: everyone who can reach that port gets a root shell. That"
	echo "WARNING: includes the other apps on this device."
	set -- "$@" --extra-listen ":$HTTP_PORT" --allow-anonymous
fi

if [ "$tailscale" != "true" ]; then
	echo "Tailscale is off."
	exec "$@"
fi

echo "Joining the tailnet as device '${hostname:-ha-rex}'"
set -- "$@" --tailscale --tailscale-hostname "${hostname:-ha-rex}"

# Without this, Rex lets in only the device's owner. It is an option of its
# own, and not implied by the tag, because it takes effect on every start, also
# on a device that signed in without the tag and still has an owner.
if [ "$allow_members" = "true" ]; then
	echo "Letting in every tailnet member that the tailnet's ACLs allow."
	set -- "$@" --tailscale-allow-tailnet-members
fi

# The tag only applies when the device signs in. Changing it later does nothing
# until the device signs in again.
if [ -n "$tag" ]; then
	set -- "$@" --tailscale-advertise-tag "$tag"
fi

if [ -n "$auth_key" ]; then
	# The key goes in on standard input, so it never appears in the process list.
	exec "$@" --tailscale-auth-key-file - <<KEY
$auth_key
KEY
fi

echo "No auth key set. If this device is not signed in yet, open the sign-in link below."
exec "$@"
