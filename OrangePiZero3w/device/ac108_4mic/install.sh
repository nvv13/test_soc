#!/bin/sh
# AC108 4-mic на Orange Pi Zero 3W (Allwinner A733, 6.6.98-sun60iw2)
# Использование (на плате, от nvv):
#   cd ac108_4mic && ./install.sh        # сборка + установка + reboot
#   cd ac108_4mic && ./install.sh --no-reboot
set -e
cd "$(dirname "$0")"

if [ "$(id -u)" != 0 ]; then
    echo "${AC108_SUDO_PW:-or3zw\$need}" | sudo -S -p '' -v
    SUDO="sudo -n"
else
    SUDO=""
fi

# 1. Заголовки ядра: /lib/modules/$(uname -r)/build
if [ ! -f /lib/modules/$(uname -r)/build/Makefile ]; then
    echo "== заголовки ядра не найдены, ставлю linux-headers-current-sun60iw2"
    $SUDO dpkg -i /opt/linux-headers-current-sun60iw2_1.0.0_arm64.deb || \
    $SUDO apt-get install -y linux-headers-current-sun60iw2
fi

# 2. Сборка snd-soc-ac108.ko (ac108.c: slave, CBS_CFS; ac101.c: stream_active)
echo "== make snd-soc-ac108.ko"
(cd driver && make clean >/dev/null 2>&1 || true)
(cd driver && make)
$SUDO cp driver/snd-soc-ac108.ko /lib/modules/$(uname -r)/kernel/sound/soc/codecs/
$SUDO depmod -a

# 3. DT-оверлей -> .dtbo
echo "== dtc ac108-overlay.dts"
dtc -@ -b 0 -Wno-unit_address_vs_reg -I dts -O dtb \
    -o /tmp/sun60i-a733-ac108.dtbo overlay/ac108-overlay.dts
$SUDO cp /tmp/sun60i-a733-ac108.dtbo /boot/dtb/allwinner/overlay/

# 4. Автозагрузка модуля + оверлея
echo "snd-soc-ac108" | $SUDO tee /etc/modules-load.d/ac108.conf >/dev/null
if grep -q '^overlays=' /boot/orangepiEnv.txt; then
    $SUDO sed -i 's/^overlays=.*/overlays=i2c0 ac108/' /boot/orangepiEnv.txt
else
    echo "overlays=i2c0 ac108" | $SUDO tee -a /boot/orangepiEnv.txt >/dev/null
fi

echo "OK: arecord -l должен показать card 1: ac108"
[ "$1" = "--no-reboot" ] || { echo "reboot..."; $SUDO reboot; }
