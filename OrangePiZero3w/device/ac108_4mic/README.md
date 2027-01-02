# AC108 4-mic на Orange Pi Zero 3W

ReSpeaker 4-Mic Array (AC108) на Orange Pi Zero 3W
(Allwinner A733, Debian Bookworm, ядро `6.6.98-sun60iw2`).
Только захват, без светодиодов. Работает через встроенный
`allwinner,sunxi-snd-mach` + внешний `snd-soc-ac108.ko`.

## Подключение (40-pin)

| ReSpeaker | Orange Pi | Сигнал |
|---|---|---|
| Pin 1 | Pin 1 | 3.3V |
| Pin 39 | Pin 39 | GND |
| Pin 3 | Pin 3 | SDA / PB3 (`twi0`) |
| Pin 5 | Pin 5 | SCL / PB2 (`twi0`) |
| Pin 12 | Pin 12 | BCLK / PB5 (`i2s0_plat`) |
| Pin 35 | Pin 35 | LRCK / PB6 (`i2s0_plat`) |
| Pin 38 | Pin 38 | DIN / PB8 (`i2s0_plat`, RX) |

5V, SPI и LED_EN не нужны. MCLK с платы не нужен:
AC108 — slave, такты даёт `i2s0_plat`.

## Развёртывание

```sh
# на ПК: скопировать папку ac108_4mic на плату
scp -r ac108_4mic nvv@192.168.1.233:/home/nvv/

# на плате (nvv@192.168.1.233):
cd ~/ac108_4mic
./install.sh            # сборка, установка, reboot
```

`install.sh` делает:

1. Ставит заголовки ядра из `/opt/linux-headers-current-sun60iw2_1.0.0_arm64.deb`
   (если `/lib/modules/$(uname -r)/build` отсутствует).
2. Собирает `driver/snd-soc-ac108.ko` и кладёт в
   `/lib/modules/6.6.98-sun60iw2/kernel/sound/soc/codecs/`.
3. Компилирует `overlay/ac108-overlay.dts` → `/boot/dtb/allwinner/overlay/sun60i-a733-ac108.dtbo`.
4. Пишет `/etc/modules-load.d/ac108.conf` и
   `overlays=i2c0 ac108` в `/boot/orangepiEnv.txt`.

Предварительно собранный модуль — `prebuilt/snd-soc-ac108.ko`
(только для `6.6.98-sun60iw2`).

## Проверка

```sh
arecord -l
# card 1: ac108 [ac108], device 0: sunxi-snd-plat-i2s-ac10x-codec0

arecord -D hw:1,0 -c 4 -r 16000 -f S32_LE -t wav -d 15 /home/nvv/test_4ch.wav
python3 test/check.py /home/nvv/test_4ch.wav
# ch0..ch3 rms≈560k–870k, max/min ±20M, каналы разные -> OK
```

48 kHz тоже работает: `-r 48000`.

## Состав

```
ac108_4mic/
  install.sh            # всё-в-одном
  overlay/ac108-overlay.dts   # sunxi-snd-mach, capture-only, dsp_a,
                             # slot-num=4, slot-width=32,
                             # frame/bitclock-master=<&i2s0_plat>,
                             # rxfifo-pinmap=<0>, chmap=<0 1 2 3>
  driver/
    ac108.c             # из ReSpeaker_Seeed_VoiceCard (saidijongo),
                       # патч под 6.6: stream_active(), legacy_dai_naming=0,
                       # probe/remove, stub seeed_voice_card_register_set_clock(),
                       # ac108_prepare->set_clock(1), trigger->0,
                       # aif_shutdown->set_clock(0);
                       # КЛЮЧЕВОЕ: ac108_set_fmt() принудительно CBS_CFS (slave)
    ac101.c            # аналогично stream_active()
    ac108.h ac101_regs.h ac10x.h Makefile
  prebuilt/snd-soc-ac108.ko
  test/check.py, test/test_4ch.wav  # эталонная запись 16 kHz
```

Исходник: https://github.com/saidijongo/ReSpeaker_Seeed_VoiceCard.git
(коммит `50af29f`).


[AC108_Datasheet](doc/AC108_Datasheet_V1_1.pdf)

[ReSpeaker_4-Mic_Array_for_Raspberry_Pi](doc/ReSpeaker_4-Mic_Array_for_Raspberry_Pi_v1_0.pdf)

[микрофон_SPU0414HR5H-SB](doc/микрофон_SPU0414HR5H-SB.pdf)
