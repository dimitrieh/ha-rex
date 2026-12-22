# Pinned to a digest, so every build starts from the same image. Dependabot
# opens a pull request when Alpine publishes a newer one.
FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

# The Rex release this app holds. scripts/update-rex.sh raises it when Rex
# publishes a new one. The build installs exactly this version, so on the
# stable channel, the default, a device never runs a Rex that the release
# workflow has not built and checked. Rex's stable apk repository only lists
# its latest release, so between a new Rex release and the commit that raises
# this line, a build of this file fails.
ARG REX_VERSION=1.0.1-r0

# The Home Assistant CLI (`ha`), pinned by checksum per architecture.
ARG HA_CLI_VERSION=6.1.1
ARG HA_CLI_SHA256_AARCH64=750115a682e84445573461e3c6b6291fbf7076afd762361ee94a4317f4024ce5
ARG HA_CLI_SHA256_AMD64=15abe91b943025a0625e2d1cef3b38d04249e4d27dc00a315db3098c05f9533e

# Fail a RUN step when a command in a pipe fails.
SHELL ["/bin/ash", "-o", "pipefail", "-c"]

# The tools are not pinned to exact versions: they follow the Alpine release.
# hadolint ignore=DL3018
RUN apk add --no-cache \
        bash \
        ca-certificates \
        curl \
        git \
        jq \
        less \
        nano \
        openssh-client \
        tzdata

# Rex, from its own apk repository. apk only installs a package signed with the
# key in keys/, an RSA-4096 key. The checksum is the one Rex publishes at
# https://www.superlogical.com/rex/docs/security/post-quantum#alpine-and-freebsd
# so a key file that was swapped in this repository fails the build too.
ARG REX_KEY_SHA256=6dfabd3946c5385afc3bb49bf983c88ab5a9149fdbeb8a5e9d3c950ec01bdfec
COPY keys/hello@superlogical.com-33cd23a8.rsa.pub /etc/apk/keys/
RUN echo "${REX_KEY_SHA256}  /etc/apk/keys/hello@superlogical.com-33cd23a8.rsa.pub" | sha256sum -c - \
    && mkdir -p /etc/apk/repositories.d \
    && echo "https://pkgs.superlogical.com/rex/apk/stable" > /etc/apk/repositories.d/rex.list \
    && apk add --no-cache "rex=${REX_VERSION}" \
    && rex version

RUN case "$(apk --print-arch)" in \
        aarch64) arch=aarch64; sum="${HA_CLI_SHA256_AARCH64}" ;; \
        x86_64) arch=amd64; sum="${HA_CLI_SHA256_AMD64}" ;; \
        *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac \
    && curl -fsSL -o /usr/bin/ha \
        "https://github.com/home-assistant/cli/releases/download/${HA_CLI_VERSION}/ha_${arch}" \
    && echo "${sum}  /usr/bin/ha" | sha256sum -c - \
    && chmod 0755 /usr/bin/ha

# Sessions run as root with bash, and root's home is in /data so that shell
# history and dotfiles survive updates.
RUN sed -i 's|^root:\([^:]*\):0:0:\([^:]*\):[^:]*:[^:]*$|root:\1:0:0:\2:/data/home:/bin/bash|' /etc/passwd \
    && grep -q '^root:.*:/data/home:/bin/bash$' /etc/passwd

COPY run.sh /run.sh
RUN chmod 0755 /run.sh

CMD ["/run.sh"]
