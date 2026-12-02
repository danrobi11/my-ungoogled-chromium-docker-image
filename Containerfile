# Host X11 image for the ThinkPad Edge E425 (ALSA only, Radeon HD 6480G).
# Chromium talks to a private Pulse daemon in this image. Pulse plays
# through ALSA default. Mount the host ~/.asoundrc on /etc/asound.conf
# so default stays the analog card (hw:1,0). Nothing here installs
# Pulse on the host.
#
# podman pull ghcr.io/danrobi11/ungoogled-chromium:latest
# podman run -d --name ungoogled-chromium --shm-size=1g --security-opt label=disable --userns=keep-id --group-add keep-groups -e DISPLAY="$DISPLAY" -v /tmp/.X11-unix:/tmp/.X11-unix -v "$HOME/.asoundrc":/etc/asound.conf:ro -v "$HOME":"$HOME" -v "$HOME/ungoogled-chromium-config":/home/chromeuser/.config -v "$HOME/Downloads":/home/chromeuser/Downloads --device /dev/dri --device /dev/snd ghcr.io/danrobi11/ungoogled-chromium:latest

FROM fedora:rawhide

RUN dnf install -y --setopt=install_weak_deps=False \
    gtk3 \
    atk \
    at-spi2-atk \
    at-spi2-core \
    pango \
    cairo \
    gdk-pixbuf2 \
    libX11 \
    libX11-xcb \
    libXext \
    libXcursor \
    libXi \
    libXrandr \
    libXcomposite \
    libXdamage \
    libXfixes \
    libXrender \
    libXScrnSaver \
    libXtst \
    libxkbcommon \
    libxkbcommon-x11 \
    libxcb \
    libxshmfence \
    mesa-dri-drivers \
    mesa-libGL \
    mesa-libgbm \
    libglvnd-glx \
    libglvnd-egl \
    libdrm \
    alsa-lib \
    alsa-utils \
    pulseaudio \
    pulseaudio-utils \
    nss \
    nspr \
    cups-libs \
    pciutils-libs \
    libexif \
    dbus-libs \
    dbus-daemon \
    dbus-x11 \
    fontconfig \
    liberation-sans-fonts \
    liberation-serif-fonts \
    liberation-mono-fonts \
    dejavu-sans-fonts \
    dejavu-sans-mono-fonts \
    google-noto-emoji-color-fonts \
    wget \
    jq \
    xz \
    ca-certificates && \
    dnf clean all && \
    fc-cache -f

# Analog card only. udev detection would prefer HDMI card 0.
# tsched=0 is the smoother path on the E425 CX20590.
# One continued RUN: this podman builder treats a heredoc as new instructions.
RUN printf '%s\n' \
    '.fail' \
    '' \
    'load-module module-native-protocol-unix auth-anonymous=1' \
    '' \
    'load-module module-alsa-sink device=default tsched=0' \
    'load-module module-alsa-source device=default tsched=0' \
    'load-module module-always-sink' \
    > /etc/pulse/default.pa

RUN printf '\nexit-idle-time = -1\nflat-volumes = no\n' >> /etc/pulse/daemon.conf

RUN printf '%s\n' \
    '#!/bin/sh' \
    'set -eu' \
    '' \
    'export HOME=/home/chromeuser' \
    'export USER=chromeuser' \
    'export XDG_RUNTIME_DIR="$${XDG_RUNTIME_DIR:-/tmp/runtime-chromeuser}"' \
    'export NO_AT_BRIDGE=1' \
    '' \
    'mkdir -p "$$XDG_RUNTIME_DIR" /home/chromeuser/.config/chromium /home/chromeuser/Downloads' \
    'chmod 700 "$$XDG_RUNTIME_DIR"' \
    '' \
    'if [ -z "$${DBUS_SESSION_BUS_ADDRESS:-}" ]; then' \
    '  eval "$$(dbus-launch --sh-syntax)" || true' \
    'fi' \
    '' \
    'if ! pulseaudio --check >/dev/null 2>&1; then' \
    '  pulseaudio --daemonize=no --exit-idle-time=-1 >/tmp/pulse.log 2>&1 &' \
    'fi' \
    '' \
    'exec /opt/ungoogled-chromium/chrome --ozone-platform=x11 --use-gl=angle --use-angle=gl --disable-features=Vulkan,VaapiVideoDecoder --renderer-process-limit=2 --no-first-run --no-default-browser-check --user-data-dir=/home/chromeuser/.config/chromium "$$@"' \
    > /usr/local/bin/ungoogled-chromium && \
    chmod 755 /usr/local/bin/ungoogled-chromium

RUN printf '%s\n' \
    '#!/bin/sh' \
    'set -eu' \
    'wget -qO /tmp/release.json https://api.github.com/repos/ungoogled-software/ungoogled-chromium-portablelinux/releases/latest' \
    'name=$(jq -r ".assets[].name" /tmp/release.json | grep -F x86_64_linux.tar.xz)' \
    'url=$(jq -r --arg name "$name" ".assets[] | select(.name == \$name) | .browser_download_url" /tmp/release.json)' \
    'sum=$(jq -r --arg name "$name" ".assets[] | select(.name == \$name) | .digest" /tmp/release.json | sed "s/^sha256://")' \
    'test -n "$name"' \
    'test -n "$url"' \
    'test -n "$sum"' \
    'wget -O /tmp/ungoogled-chromium.tar.xz "$url"' \
    'echo "$sum  /tmp/ungoogled-chromium.tar.xz" | sha256sum -c -' \
    'tar -xJf /tmp/ungoogled-chromium.tar.xz -C /opt' \
    'dir=$(basename "$name" .tar.xz)' \
    'mv "/opt/$dir" /opt/ungoogled-chromium' \
    'rm -f /tmp/ungoogled-chromium.tar.xz /tmp/release.json' \
    'chmod 755 /opt/ungoogled-chromium/chrome /opt/ungoogled-chromium/chrome-wrapper' \
    > /tmp/fetch-chromium.sh && \
    chmod 755 /tmp/fetch-chromium.sh && \
    /tmp/fetch-chromium.sh && \
    rm -f /tmp/fetch-chromium.sh

RUN useradd -m -u 1000 chromeuser && \
    mkdir -p /home/chromeuser/.config/chromium /home/chromeuser/Downloads && \
    chown -R chromeuser:chromeuser /home/chromeuser

USER chromeuser
WORKDIR /home/chromeuser
ENTRYPOINT ["/usr/local/bin/ungoogled-chromium"]
