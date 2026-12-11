#!/bin/sh
# Post-install setup script for samsung-r8q Home Assistant appliance.
# Expands rootfs, installs resize2fs & Docker stack (Home Assistant, Mosquitto,
# Zigbee2MQTT, OpenThread Border Router, Matter Server), and enables services.
set -eu

if [ "$(id -u)" -ne 0 ]; then
	echo "Please run as root (e.g. sudo $0)" >&2
	exit 1
fi

TZ_VAL="${TZ:-$(cat /etc/timezone 2>/dev/null || echo UTC)}"

enable_service() {
	_svc="$1"
	if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
		systemctl enable --now "$_svc"
	elif command -v rc-update >/dev/null 2>&1; then
		rc-update add "$_svc" default
		rc-service "$_svc" start
	else
		echo "Warning: unknown init system; please enable $_svc manually" >&2
	fi
}

expand_rootfs() {
	ROOT_DEV="$(findmnt -n -o SOURCE / 2>/dev/null || awk '$2 == "/" { print $1; exit }' /proc/mounts)"
	if [ -z "$ROOT_DEV" ] || [ ! -b "$ROOT_DEV" ]; then
		echo "Warning: could not determine block device for / ($ROOT_DEV), skipping resize" >&2
		return 0
	fi

	echo "=== Expanding root partition ($ROOT_DEV) to maximum ==="
	if command -v growpart >/dev/null 2>&1; then
		case "$ROOT_DEV" in
			/dev/*p[0-9]*)
				_disk="${ROOT_DEV%p[0-9]*}"
				_part="${ROOT_DEV##*p}"
				growpart "$_disk" "$_part" || true
				;;
			/dev/[a-z]*[0-9])
				_disk="$(echo "$ROOT_DEV" | sed 's/[0-9]*$//')"
				_part="$(echo "$ROOT_DEV" | sed 's/^[^0-9]*//')"
				if [ -b "$_disk" ] && [ -n "$_part" ]; then
					growpart "$_disk" "$_part" || true
				fi
				;;
		esac
	fi

	resize2fs "$ROOT_DEV" || true
}

install_docker() {
	echo "=== Installing and enabling Docker ==="
	if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
		apk add --interactive=no docker
	else
		apk add --interactive=no docker docker-openrc
	fi

	_user=$(awk -F: '$3 == 10000 { print $1 }' /etc/passwd)
	if [ -n "$_user" ]; then
		addgroup "$_user" docker || true
	fi

	enable_service docker

	_i=0
	while [ "$_i" -lt 30 ]; do
		if docker info >/dev/null 2>&1; then
			break
		fi
		_i=$((_i + 1))
		sleep 1
	done
}

install_container() {
	_name="$1"
	_image="$2"
	shift 2

	echo "=== Setting up container: $_name ($_image) ==="
	if ! docker image inspect "$_image" >/dev/null 2>&1; then
		docker pull "$_image"
	fi
	if ! docker ps -a --format '{{.Names}}' | grep -qx "$_name"; then
		docker create \
			--name "$_name" \
			--network=host \
			--restart=unless-stopped \
			"$@" \
			"$_image"
	fi
	docker start "$_name"
}

setup_homeassistant() {
	mkdir -p /var/lib/homeassistant
	install_container homeassistant "ghcr.io/home-assistant/home-assistant:stable" \
		--cap-add=NET_ADMIN \
		--cap-add=NET_RAW \
		-e "TZ=$TZ_VAL" \
		-v /var/lib/homeassistant:/config \
		-v /run/dbus:/run/dbus:ro
}

setup_mosquitto() {
	mkdir -p /var/lib/mosquitto/config /var/lib/mosquitto/data /var/lib/mosquitto/log
	if [ ! -f /var/lib/mosquitto/config/mosquitto.conf ]; then
		cat > /var/lib/mosquitto/config/mosquitto.conf <<EOF
listener 1883
allow_anonymous true
persistence true
persistence_location /mosquitto/data/
log_dest file /mosquitto/log/mosquitto.log
EOF
	fi
	install_container mosquitto "eclipse-mosquitto:latest" \
		-v /var/lib/mosquitto/config:/mosquitto/config \
		-v /var/lib/mosquitto/data:/mosquitto/data \
		-v /var/lib/mosquitto/log:/mosquitto/log
}

setup_zigbee2mqtt() {
	mkdir -p /var/lib/zigbee2mqtt
	install_container zigbee2mqtt "koenkk/zigbee2mqtt:latest" \
		--privileged \
		-e "TZ=$TZ_VAL" \
		-v /var/lib/zigbee2mqtt:/app/data \
		-v /run/udev:/run/udev:ro
}

setup_otbr() {
	mkdir -p /var/lib/otbr
	_infra_if="$(ip route show default 2>/dev/null | awk '{print $5; exit}')"
	_infra_if="${_infra_if:-wlan0}"
	install_container otbr "openthread/otbr:latest" \
		--privileged \
		-e "OT_INFRA_IF=$_infra_if" \
		-v /var/lib/otbr:/var/lib/thread
}

setup_matter_server() {
	mkdir -p /var/lib/matter-server
	install_container matter-server "ghcr.io/home-assistant-libs/python-matter-server:stable" \
		-v /var/lib/matter-server:/data \
		-v /run/dbus:/run/dbus:ro
}

expand_rootfs

if [ -x /etc/init.d/networkmanager ] && command -v rc-update >/dev/null 2>&1; then
	rc-update del networking boot 2>/dev/null || true
	rc-update del networking default 2>/dev/null || true
	rc-update add networkmanager default
	rc-service networkmanager start || true
elif command -v NetworkManager >/dev/null 2>&1 && command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
	systemctl enable --now NetworkManager || true
fi

install_docker

if command -v chronyd >/dev/null 2>&1; then
	enable_service chronyd || true
fi

enable_service dbus || true
enable_service bluetooth || true

setup_mosquitto
setup_zigbee2mqtt
setup_otbr
setup_matter_server

echo "=== Setting up and enabling Home Assistant service ==="
setup_homeassistant
enable_service homeassistant

echo "=== Enabling Home Assistant Kiosk ==="
if ! grep -q '^WLR_RENDERER=' /etc/environment 2>/dev/null; then
	echo 'WLR_RENDERER=pixman' >> /etc/environment
fi

if [ -d /usr/share/cage-ui ] || command -v cage >/dev/null 2>&1; then
	mkdir -p /etc/cage-ui
	cat > /etc/cage-ui/hass-kiosk.sh <<EOF
export WLR_RENDERER=pixman
CAGE_UI_COMMAND="/usr/libexec/hass-kiosk-run"
EOF
else
	enable_service hass-kiosk
fi

if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
	mkdir -p /etc/systemd/system/tinydm.service.d
	cat > /etc/systemd/system/tinydm.service.d/wlr.conf <<EOF
[Service]
Environment=WLR_RENDERER=pixman
EOF
	systemctl daemon-reload
	systemctl enable tinydm || true
	systemctl restart tinydm || true
elif command -v rc-update >/dev/null 2>&1; then
	mkdir -p /etc/conf.d
	if ! grep -q 'WLR_RENDERER=' /etc/conf.d/tinydm 2>/dev/null; then
		echo 'export WLR_RENDERER=pixman' >> /etc/conf.d/tinydm
	fi
	rc-update add tinydm default || true
	rc-service tinydm restart || true
fi

echo "=== hass-prepare.sh complete ==="
