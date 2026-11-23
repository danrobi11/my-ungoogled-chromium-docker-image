# my-ungoogled-chromium-docker-image
ungoogled-chromium-docker-image

## How to

### Pull the image:

```
podman pull ghcr.io/danrobi11/ungoogled-chromium:latest
```
### Create the `ungoogled-chromium-config` directory:
```
mkdir -p ~/ungoogled-chromium-config
```
### Add this to the end of `~/.bashrc` (or ~/.bash_profile):

```
# Allow local X11 access for containers
if [ -n "$DISPLAY" ]; then
  xhost +SI:localuser:$(id -un) >/dev/null 2>&1
fi
```

Note: If you use a desktop environment. Put a `xhost-local.desktop` file in `~/.config/autostart/`:

```
[Desktop Entry]
Type=Application
Name=Xhost Local
Exec=xhost +SI:localuser:%u
X-GNOME-Autostart-enabled=true
```

### Create the `ungoogled-chromium` container:
```
podman run -it --rm --name ungoogled-chromium --shm-size=1g --security-opt label=disable --userns=keep-id --network=host --group-add keep-groups -e DISPLAY="$DISPLAY" -v /tmp/.X11-unix:/tmp/.X11-unix -v /etc/hosts:/etc/hosts:ro -v "$HOME/.asoundrc":/etc/asound.conf:ro -v "$HOME":"$HOME" -v "$HOME/ungoogled-chromium-config":/home/chromeuser/.config -v "$HOME/Downloads":/home/chromeuser/Downloads --device /dev/dri --device /dev/snd ghcr.io/danrobi11/ungoogled-chromium:latest
```
