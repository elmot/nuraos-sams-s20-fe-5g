#!/bin/sh
set +x
. "$(dirname "$0")"/activate.sh || exit 1
pmbootstrap --version
WORK_DIR=$(realpath -m "$XDG_CONFIG_HOME/../.local/var/pmbootstrap")
APORTS_DIR=$(realpath -m "$XDG_CONFIG_HOME/../pmaports")
echo
echo Adding fake git remote \(existing upstream may be reported\)...
git -C $XDG_CONFIG_HOME/../pmaports remote add upstream https://gitlab.postmarketos.org/postmarketOS/pmaports.git
echo Writing config...
mkdir -p $XDG_CONFIG_HOME
cat > $XDG_CONFIG_HOME/pmbootstrap_v3.cfg <<EOF
[pmbootstrap]
work = $WORK_DIR
aports = $APORTS_DIR
device = samsung-r8q
extra_packages = hass-starter
user = user
ui = i3wm
channel = edge
locale = en_US
hostname = sams-r8q
jobs = 10
timezone = UTC

[providers]
postmarketos-base-ui-audio-backend = postmarketos-base-ui-audio-backend-pipewire
EOF
echo Execution 'pmbootstrap init'...
pmbootstrap init

