#!/bin/sh
# Raises the app to the latest Rex release, if there is a newer one.
#
# It reads the version Rex's apk repository offers for every architecture the
# app supports. When all of them offer the same version and it is newer than
# the one in rex/Dockerfile, it writes that version to rex/Dockerfile and
# rex/config.yaml, and adds a section for it to rex/CHANGELOG.md.
#
# It prints three lines, and appends them to $GITHUB_OUTPUT when that is set:
#
#   updated=1.0.2          the new app version, or empty when nothing changed
#   version=1.0.2          the app version in rex/config.yaml after this run
#   rex_version=1.0.2-r0   the Rex package version in rex/Dockerfile after this run
#
# Usage: scripts/update-rex.sh [REPOSITORY-ROOT]
set -eu

ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
REPO="https://pkgs.superlogical.com/rex/apk/stable"
DOCKERFILE="$ROOT/rex/Dockerfile"
CONFIG="$ROOT/rex/config.yaml"
CHANGELOG="$ROOT/rex/CHANGELOG.md"
NOTES="https://www.superlogical.com/rex/changelog"

# offered ARCH prints the rex version in the repository's index for ARCH, such
# as 1.0.1-r0.
offered() {
	curl -fsSL "$REPO/$1/APKINDEX.tar.gz" \
		| tar -xzO -f - APKINDEX 2>/dev/null \
		| awk -v RS= '/(^|\n)P:rex(\n|$)/ { n = split($0, lines, "\n"); for (i = 1; i <= n; i++) if (lines[i] ~ /^V:/) print substr(lines[i], 3) }'
}

pinned_rex() {
	sed -n 's/^ARG REX_VERSION=//p' "$DOCKERFILE"
}

app_version() {
	sed -n 's/^version: "\(.*\)"$/\1/p' "$CONFIG"
}

# report UPDATED prints the three result lines.
report() {
	for line in "updated=$1" "version=$(app_version)" "rex_version=$(pinned_rex)"; do
		echo "$line"
		if [ -n "${GITHUB_OUTPUT:-}" ]; then
			echo "$line" >> "$GITHUB_OUTPUT"
		fi
	done
}

current="$(pinned_rex)"
if [ -z "$current" ] || [ -z "$(app_version)" ]; then
	echo "no ARG REX_VERSION in $DOCKERFILE, or no version in $CONFIG" >&2
	exit 1
fi

latest=""
for arch in x86_64 aarch64; do
	versions="$(offered "$arch")"
	# Every line has to be a plain release in apk's form, such as 1.0.2-r0.
	# A suffixed version such as 1.1.0_rc1-r0 is refused, because sort -V
	# does not order those the way apk does.
	if [ -z "$versions" ] || printf '%s\n' "$versions" | grep -Evqx '[0-9]+(\.[0-9]+)*-r[0-9]+'; then
		echo "unexpected rex version for $arch: '$versions'" >&2
		exit 1
	fi
	# The index may list older releases too. Take the highest.
	version="$(printf '%s\n' "$versions" | sort -V | tail -n 1)"
	if [ -n "$latest" ] && [ "$version" != "$latest" ]; then
		# A release is still being published. Try again on the next run.
		echo "architectures disagree ($latest, $version); nothing changed"
		report ""
		exit 0
	fi
	latest="$version"
done

echo "pinned: $current, offered: $latest"

newest="$(printf '%s\n%s\n' "$current" "$latest" | sort -V | tail -n 1)"
if [ "$latest" = "$current" ] || [ "$newest" != "$latest" ]; then
	report ""
	exit 0
fi

# The app's version is Rex's version without the package release, so 1.0.2-r0
# becomes 1.0.2. The app's version never goes down and always changes, because
# Home Assistant only fetches an image when it does. So when that version is
# not above the current one, which happens when Rex re-releases a package
# (1.0.2-r1) or the app's version was raised by hand (1.0.2.1), the current
# version gets its next revision instead: 1.0.2 becomes 1.0.2.1, and 1.0.2.1
# becomes 1.0.2.2.
old_version="$(app_version)"
new_version="${latest%-r*}"
highest="$(printf '%s\n%s\n' "$old_version" "$new_version" | sort -V | tail -n 1)"
if [ "$new_version" = "$old_version" ] || [ "$highest" != "$new_version" ]; then
	case "$old_version" in
		*.*.*.*.*)
			echo "cannot raise app version '$old_version'" >&2
			exit 1
			;;
		*.*.*.*) new_version="${old_version%.*}.$((${old_version##*.} + 1))" ;;
		*.*.*) new_version="$old_version.1" ;;
		*)
			echo "cannot raise app version '$old_version'" >&2
			exit 1
			;;
	esac
fi

sed -i.bak "s/^ARG REX_VERSION=.*/ARG REX_VERSION=$latest/" "$DOCKERFILE"
sed -i.bak "s/^version: .*/version: \"$new_version\"/" "$CONFIG"
rm -f "$DOCKERFILE.bak" "$CONFIG.bak"

if [ "$(pinned_rex)" != "$latest" ] || [ "$(app_version)" != "$new_version" ]; then
	echo "could not write the new version" >&2
	exit 1
fi

# The changelog gets a section for the new version, above the newest one. Home
# Assistant shows the changelog next to the update. Rex's own release notes
# have an anchor for each server release, such as #server-1.0.2.
rex_release="${latest%-r*}"
awk -v version="$new_version" -v rex="$rex_release" -v notes="$NOTES" '
	function section() {
		print "## " version
		print ""
		print "- Rex " rex ". See"
		print "  [Rex\047s release notes](" notes "#server-" rex ")."
		print ""
		done = 1
	}
	/^## / && !done { section() }
	{ print }
	END { if (!done) { print ""; section() } }
' "$CHANGELOG" > "$CHANGELOG.new"
mv "$CHANGELOG.new" "$CHANGELOG"

if ! grep -qx "## $new_version" "$CHANGELOG"; then
	echo "could not write the changelog" >&2
	exit 1
fi

report "$new_version"
