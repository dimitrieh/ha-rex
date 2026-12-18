#!/bin/sh
# Starts the Rex server as its own Tailscale device.
#
# Everything that has to survive an update lives in /data: Rex's state (sessions
# and the Tailscale login) in /data/rex, and root's home in /data/home.
set -eu

OPTIONS=/data/options.json

option() {
	jq -r --arg key "$1" '.[$key] // empty' "$OPTIONS"
}

hostname="$(option hostname)"
tag="$(option tag)"
auth_key="$(option auth_key)"
allow_members="$(option allow_tailnet_members)"
log_level="$(option log_level)"

export HOME=/data/home
export SHELL=/bin/bash
mkdir -p /data/home /data/rex
chmod 0700 /data/home /data/rex
cd /data/home

echo "Starting $(rex version | head -n 1) as tailnet device '${hostname:-ha-rex}'"

set -- rex server run \
	--state-dir /data/rex \
	--tailscale \
	--tailscale-hostname "${hostname:-ha-rex}" \
	--log-level "${log_level:-info}"

# Without this, Rex lets in only the device's owner. It is an option of its
# own, and not implied by the tag, because it takes effect on every start, also
# on a device that signed in without the tag and still has an owner.
if [ "$allow_members" = "true" ]; then
	echo "Letting in every tailnet member that the tailnet's ACLs allow."
	set -- "$@" --tailscale-allow-tailnet-members
fi

# The tag only applies when the device signs in. Changing it later does nothing
# until the device signs in again. A tagged device has no owner, so Rex refuses
# a tag unless tailnet members are let in.
if [ -n "$tag" ]; then
	if [ "$allow_members" != "true" ]; then
		echo "A tag is set, but 'Let in tailnet members' is off." >&2
		echo "A tagged device has no owner, so Rex would let nobody in. Turn the option on, or clear the tag." >&2
		exit 1
	fi
	set -- "$@" --tailscale-advertise-tag "$tag"
fi

# Rex's own config file, if the user put one in the app's config folder.
if [ -f /config/init.lua ]; then
	set -- "$@" --config /config/init.lua
fi

if [ -n "$auth_key" ]; then
	# The key goes in on standard input, so it never appears in the process list.
	exec "$@" --tailscale-auth-key-file - <<EOF
$auth_key
EOF
fi

echo "No auth key set. If this device is not signed in yet, open the sign-in link below."
exec "$@"
