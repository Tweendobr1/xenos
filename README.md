# XENos Linux

XENos — дистрибутив на базе **Arch Linux** с рабочим столом **KDE Plasma** и
собственным графическим установщиком **XENos Setup** (перебрендированный
Calamares). ISO компактное: внутри лежит только маленький базовый rootfs
(с pacman и фирменным пакетом `xenos-base`), а KDE Plasma и софт скачиваются
из репозиториев Arch при установке. Нужен интернет.

> Независимый проект, не связанный с Arch Linux, KDE e.V. или Calamares.

## Скачать

- **Страница проекта:** [tweendobr1.github.io/xenos](https://tweendobr1.github.io/xenos/) — описание, скриншоты, инструкция по установке и все ссылки на загрузку.
- **Одним файлом (Google Диск):** [xenos-net-2026.12.18-x86_64.iso](https://drive.google.com/open?id=1EjgEHPDj29zAArU2aSvvnxqKGRA_MtWo) — 2,72 ГиБ, ничего склеивать не нужно.
- **Зеркало Internet Archive:** [archive.org/details/xenos-linux-2026-12-18](https://archive.org/details/xenos-linux-2026-12-18) — ISO целиком, прямые ссылки, контрольные суммы и торрент.
- **GitHub Releases:** [xenos-net-2026.12.18](https://github.com/Tweendobr1/xenos/releases/tag/xenos-net-2026.12.18) — ISO разбит на две части (`part01` и `part02`), так как GitHub ограничивает файл релиза 2 ГиБ. Части склеиваются командами `copy /b` (Windows) или `cat` (Linux/macOS); инструкция и контрольные суммы — в описании релиза.

SHA-256 целого ISO: `bb8bf3e43fa5d017221ae9c1eded917ee4c431d4b111ecab5b5cf9275d0d8a23`.

## Что внутри

- Ядро Linux, firmware, microcode (Intel + AMD), systemd.
- KDE Plasma 6, Plasma Login Manager (экран входа), Dolphin, Konsole, Kate,
  Ark, Gwenview, Spectacle,
  Discover, Firefox, PipeWire, NetworkManager, Bluetooth, CUPS, Noto/DejaVu.
- **XENos Setup** — Calamares с брендингом XENos: разметка диска, язык,
  раскладка, часовой пояс, пользователь, GRUB (BIOS и UEFI).
- **fastfetch с логотипом XENos** — собственный ASCII-логотип и готовый набор
  модулей. Доступен как `fastfetch` и как `xenosfetch`.
- **Собственные команды**: `xenos-info` (инфокарта + fastfetch),
  `xenos-update` (обёртка над `pacman -Syu`), `xenos-firstboot`.
- **Своё окружение**: zsh + starship по умолчанию для новых пользователей,
  фирменные обои, цветовая схема Plasma `XENos`, фон GRUB и свой MOTD.
  При первом входе обои и схема применяются автоматически.
- **Plymouth-сплэш XENos** — свой логотип при загрузке (ядро запускается с
  `quiet splash`, тема `xenos` прописана в initramfs и `plymouthd.conf`).
- **Гайд для новичка** — `xenos-guide`: HTML-страница с основами Arch/pacman,
  sudo, AUR, systemd, сети и решением проблем. Открывается автоматически при
  первом входе, а также есть в меню и на рабочем столе.
- Дополнительный софт: `bat`, `fd`, `ripgrep`, `fzf`, `zsh`,
  `zsh-autosuggestions`, `zsh-syntax-highlighting`, `tmux`, `tree`, `jq`,
  `starship`.
- Загрузка ISO: BIOS (syslinux) и UEFI (systemd-boot).
- Live-сессия: `liveuser`, без пароля, sudo без пароля. Plasma Login Manager
  автоматически входит в полноценный рабочий стол **KDE Plasma (Wayland)** с
  фирменными обоями и схемой XENos, а поверх него автоматически запускается **XENos
  Setup** (Calamares работает от root через XWayland). Без интернета вместо
  установщика открывается помощник настройки сети (`nmtui`).
- Русский и английский языки, раскладки US/RU (Alt+Shift).
- **Online-установка**: пакеты целевой системы (включая KDE Plasma и софт) качаются
  из Arch по сети. Нужен работающий интернет (кабельный — идеально).

## Требования для сборки

Сборка возможна только на Linux x86_64. Нужен Arch Linux (физический, VM или
контейнер) и примерно 20 ГБ свободного места. Во время сборки нужен интернет:
пакеты целевой системы скачиваются из репозиториев Arch, а Calamares собирается
из AUR. Во время установки нужен интернет.

```bash
sudo pacman -S --needed \
  archiso squashfs-tools arch-install-scripts syslinux \
  dosfstools mtools libisoburn

sudo ./build.sh
```

`build.sh` сам установит build-зависимости Calamares (`base-devel`, Qt 6,
KDE Frameworks, KPMcore, Python и т.д.), создаст временного пользователя
`xenos-builder`, соберёт AUR-пакет `calamares-git` и положит его в локальный
репозиторий. Стабильный AUR-пакет `calamares` не используется: он собран без
Python-модулей, а `displaymanager` и `initcpiocfg` в Calamares — Python-модули.

Готовый ISO появится в `out/`:

```
out/xenos-net-2026.12.16-x86_64.iso
```

Переменные окружения:

```bash
KEEP_WORK=1 sudo ./build.sh   # не удалять work/ после сборки (отладка)
WORK_DIR=/mnt/build/work OUT_DIR=/mnt/build/out sudo ./build.sh
CALAMARES_AUR_PKG=calamares-git sudo ./build.sh   # другой AUR-пакет Calamares
```

### Сборка на Windows

Напрямую из Windows собрать нельзя: archiso требует Linux, loop-устройства и
монтирование. Варианты:

1. **GitHub Actions (рекомендуется).** Загрузите проект в GitHub и запустите
   workflow `Build ISO` (Actions → Build ISO → Run workflow). ISO скачивается
   как artifact `xenos-iso`.
2. **Linux VM.** Arch Linux в VirtualBox/Hyper-V/VMware, скопируйте проект
   внутрь VM и выполните команды из раздела выше.
3. **Docker Desktop** (рекомендуемый путь на Windows):

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\build-in-docker.ps1
   ```

   Скрипт копирует проект в нативную ФС контейнера `/build` и качает оттуда
   только ISO. Это важно: NTFS регистронезависим, поэтому `/usr/lib/xorg`
   (папка от `xf86-input-libinput`) и `/usr/lib/Xorg` (файл от `xorg-server`)
   в Windows-монтировании считаются одним путём, и `pacstrap` падает с
   `not overwriting dir with file`.

## Запись на флешку и запуск

- **Rufus**: режим записи **DD**, а не ISO.
- **balenaEtcher**, **Ventoy** или `dd`:

  ```bash
  sudo dd if=out/xenos-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```

  Внимание: `/dev/sdX` — это флешка, а не диск с данными.

- **Secure Boot** выключен: ISO не подписан.
- В VirtualBox: EFI (или BIOS), 4 ГБ RAM, диск 30+ ГБ.

Быстрый тест в QEMU (Linux):

```bash
qemu-system-x86_64 -m 4G -smp 2 -enable-kvm -cpu host \
  -cdrom out/xenos-*.iso -boot d -vga virtio
```

Windows:

```powershell
qemu-system-x86_64.exe -m 4G -smp 2 -cdrom out\xenos-*.iso -boot d
```

## Как устроена сборка

```
config/packages-live-net.x86_64   пакеты live-системы (Plasma + Calamares)
config/packages-rootfs.x86_64     пакеты целевой системы
config/xenos-base/PKGBUILD        наш пакет с брендингом и настройками
         │
         ▼
build.sh → localrepo (calamares-git + xenos-base)
         │
         ├──→ pacstrap базового rootfs → basefs.sfs (~200–300 МБ)
         │
         ▼
config/archiso (live-профиль) → mkarchiso → xenos-net-*.iso
                                               │
                    unpackfs распаковывает basefs (там pacman и xenos-base)
                                               ▼
                              XENos Setup (модуль packages)
                              ставит пакеты из Arch по сети
```

1. `build.sh` собирает `calamares-git` из AUR и собственный пакет `xenos-base`,
   кладёт оба в локальный репозиторий `work/localrepo`.
2. `xenos-base` содержит весь фирменный брендинг: логотипы, обои, гайд, zsh,
   fastfetch, Plymouth, GRUB-фон, команды `xenos-*` и настройки.
3. Собирается маленький базовый rootfs (`base`, ядро, `xenos-base`) и сжимается
   в `basefs.sfs`. Он должен быть внутри ISO, иначе `packages` не сможет
   выполнить `pacman -Sy` в пустом целевом корне.
4. `unpackfs` распаковывает `basefs.sfs`, затем модуль `packages` качает и
   ставит остальные пакеты из `config/packages-rootfs.x86_64`.
5. `mkarchiso` собирает live-систему с Plasma и ISO. Интернет при установке обязателен.

## Структура проекта

```
xenos/
├── build.sh                         сборка пакетов + netinstall ISO
├── config/
│   ├── packages-rootfs.x86_64       пакеты целевой системы (ставятся по сети)
│   ├── packages-live-net.x86_64     пакеты live-системы (минимум)
│   ├── xenos-base/PKGBUILD          наш пакет с брендингом и настройками
│   ├── identity/                    os-release, hostname, Plymouth, mkinitcpio
│   ├── fastfetch/
│   │   ├── logo.txt                 ASCII-логотип XENos
│   │   ├── config.jsonc             конфиг fastfetch
│   │   └── xenosfetch               лаунчер с этим конфигом
│   ├── art/
│   │   ├── wallpaper.png            обои рабочего стола
│   │   └── grub-background.png      фон меню GRUB
│   ├── plymouth/
│   │   ├── logo.png                 логотип сплэша
│   │   ├── xenos.plymouth           описание темы
│   │   └── xenos.script             сценарий темы
│   ├── guide/
│   │   ├── index.html               гайд для новичка
│   │   ├── xenos-guide              лаунчер
│   │   └── xenos-guide.desktop      пункт меню / рабочего стола
│   ├── desktop/
│   │   ├── XENos.colors             цветовая схема Plasma
│   │   ├── zshrc                    zsh для новых пользователей
│   │   ├── starship.toml            промпт
│   │   ├── xenos-info / xenos-update / xenos-firstboot
│   │   ├── xenos-firstboot.desktop  автозапуск firstboot
│   │   └── motd                     приветствие в терминале
│   └── archiso/
│       ├── profiledef.sh            параметры ISO, загрузчики
│       ├── packages.x86_64          пакеты live-системы
│       ├── pacman.conf
│       ├── bootstrap_packages
│       ├── efiboot/                 UEFI systemd-boot
│       ├── syslinux/                BIOS syslinux
│       └── airootfs/
│           ├── etc/                 live-настройки, XENos Setup, экран входа
│           ├── root/customize_airootfs.sh
│           └── usr/                 брендинг, установщик, fastfetch
├── tools/make-branding.py           генератор всей фирменной графики (Python + Pillow)
├── tools/make-branding.ps1          обёртка: logo/welcome/banner для Calamares
├── tools/make-art.ps1               обёртка: обои и фон GRUB
├── tools/make-plymouth.ps1          обёртка: логотип Plymouth
└── .github/workflows/build-iso.yml  сборка ISO в GitHub Actions
```

## Настройка

### Название и брендинг

Название встречается в нескольких местах:

- `config/archiso/profiledef.sh` — `iso_name`, `iso_label`, `iso_publisher`;
- `config/archiso/airootfs/usr/share/calamares/branding/xenos/branding.desc`;
- `config/archiso/airootfs/etc/os-release` и `config/rootfs-setup.sh`
  (`/etc/os-release`, `/etc/lsb-release`, `/etc/issue`);
- `config/archiso/airootfs/etc/hostname`, `config/rootfs-setup.sh` (hostname);
- `config/archiso/airootfs/usr/share/applications/xenos-installer.desktop`,
  `config/archiso/airootfs/usr/local/bin/start-calamares`;
- имена файлов в `config/archiso/efiboot/loader/entries/` и `syslinux/`.

Если переименуете каталог брендинга (`.../branding/xenos`), не забудьте
поменять `branding: xenos` в `settings.conf`.

Ссылки `xenos.example.org` в брендинге — заглушки, замените на свои.

### Логотип fastfetch

ASCII-логотип лежит в `config/fastfetch/logo.txt` — чистая ASCII-графика
(без Unicode-блоков, чтобы одинаково рисоваться в любом терминале).
Конфиг `config/fastfetch/config.jsonc` указывает на него через
`logo.type = "file"`: префикс `$1` в строках логотипа заменяется цветом из
`logo.color.1` (`#e11d2e`, фирменный красный). Там же заданы цвета заголовков,
ключей и разделителя, набор модулей и разделитель. `xenosfetch` запускает
fastfetch именно с этим конфигом.

Вся фирменная графика (обои, фон GRUB, Plymouth, `logo.png`, `welcome.png`,
`banner.png`) генерируется из кода в стиле Crimson Shard:

```powershell
python tools\make-branding.py            # всё сразу (нужен pip install pillow)
python tools\make-branding.py calamares  # только Calamares
powershell -ExecutionPolicy Bypass -File tools\make-branding.ps1
```

Можно заменить PNG своими с теми же именами.

### Обои, темы и утилиты

- Обои `config/art/wallpaper.png` и фон GRUB `config/art/grub-background.png`
  перегенерируются командой:
  ```powershell
  powershell -ExecutionPolicy Bypass -File tools\make-art.ps1
  ```
- Цветовая схема Plasma — `config/desktop/XENos.colors` (тёмная oxblood-тема
  с красным акцентом `#e11d2e`), подключается через firstboot-скрипт при
  первом входе пользователя.
- Экран входа Plasma Login Manager тоже фирменный:
  `config/identity/plasmalogin-xenos.conf` (drop-in с обоями XENos) и
  `config/desktop/plasmalogin-branding.conf` + `xenos-login-branding`
  (при первом запуске применяет `XENos.colors` к пользователю `plasmalogin`).
  Пользовательские изменения в «Параметры системы → Экран входа» сохраняются
  в `/etc/plasmalogin.conf` и имеют приоритет.
- zsh-конфиг, starship-промпт, свои команды и MOTD лежат в `config/desktop/`:
  `zshrc`, `starship.toml`, `xenos-info`, `xenos-update`, `xenos-firstboot`,
  `motd`. Оболочка новых пользователей задаётся в
  `etc/calamares/modules/users.conf` (`shell: /bin/zsh`).
- Фон и цвета GRUB прописаны в `/etc/default/grub.d/99-xenos.cfg`
  (`config/identity/grub-xenos.cfg`: `GRUB_BACKGROUND`, `GRUB_COLOR_NORMAL`,
  `GRUB_COLOR_HIGHLIGHT`) и дублируются в `config/rootfs-setup.sh`.

### Сплэш и гайд

- Логотип загрузки: `config/plymouth/logo.png`, перегенерируется командой
  `powershell -ExecutionPolicy Bypass -File tools\make-plymouth.ps1`.
  Тема — `xenos.plymouth` и `xenos.script`, включается в initramfs хуком
  `plymouth` в `config/rootfs-setup.sh`. Параметр `splash` добавляется в
  `etc/calamares/modules/bootloader.conf`.
- Гайд новичка — `config/guide/index.html`. Это обычная HTML-страница: можно
  править текст прямо в ней. Кнопка/команда `xenos-guide` открывает её в
  браузере; при первом входе её запускает `xenos-firstboot`.

### Установщик

Конфигурация XENos Setup: `config/archiso/airootfs/etc/calamares/`.
Модули и их порядок — в `settings.conf`, параметры — в `modules/*.conf`.

Что изменено относительно стандартного Calamares:

- гибридная установка: `unpackfs` распаковывает лёгкий `basefs.sfs` (pacman,
  база, ядро, `xenos-base`), а модуль `packages` (бэкенд `pacman`) докачивает
  остальные пакеты из Arch и локального репозитория по сети; `networkcfg`
  выполняется до него, чтобы в целевом корне были DNS и зеркала;
- `partition` по умолчанию предлагает ext4/btrfs/xfs (LVM и шифрование
  отключены);
- `bootloader` ставит GRUB для BIOS и UEFI, `efiBootloaderId: xenos`;
- `users` создаёт пользователя в группе `wheel` (sudo), hostname
  `xenos-pc`;
- `displaymanager` настраивает Plasma Login Manager и Wayland-сессию `plasma`;
- `services-systemd` включает NetworkManager, Plasma Login Manager
  (`plasmalogin.service`), Bluetooth и CUPS;
- `initcpiocfg` + `initcpio` пересобирают initramfs после установки.

### Софт

- Целевая система: `config/packages-rootfs.x86_64` (включая раздел
  «XENos tools»).
- Live-система: `config/packages-live-net.x86_64` (минимум для Calamares).

Список целевой системы попадает в конфиг модуля `packages` при сборке ISO —
после изменения достаточно пересобрать ISO. Брендинг и настройки лежат в
пакете `config/xenos-base/PKGBUILD`, они тоже попадают в установку.

### Язык, время, раскладка

По умолчанию: `Europe/Moscow`, live-раскладка US/RU (Alt+Shift), live-локаль
`en_US.UTF-8`. Меняется в `etc/calamares/modules/locale.conf`,
`etc/calamares/modules/keyboard.conf` и `root/customize_airootfs.sh`.

## Ограничения

- **Secure Boot** не поддерживается: ISO и загрузчик не подписаны.
- Шифрование диска через установщик отключено
  (`enableLuksAutomatedPartitioning: false`).
- **Нужен интернет при установке**: пакеты качаются из Arch. Без сети установка
  не завершится.
- Установка занимает дольше офлайн-варианта (зависит от скорости сети).
- Базовый rootfs внутри ISO (~200–300 МБ) содержит pacman и `xenos-base`;
  остальные пакеты (включая Plasma) качаются при установке.
- Перед установкой на реальное железо проверьте ISO в VM.

## Если что-то не работает

- `mkarchiso: command not found` — установите `archiso`.
- `losetup: cannot find an unused loop device` — сборка в Docker/WSL без
  доступа к loop-устройствам; используйте VM или GitHub Actions.
- Ошибки подписей pacman — обновите keyring:
  `sudo pacman-key --init && sudo pacman-key --populate archlinux`.
- Установщик не стартует — в Konsole: `sudo -E calamares` (или «Install XENos»
  в меню).
- `fastfetch` показывает стандартный лого — проверьте, что
  `~/.config/fastfetch/config.jsonc` скопирован из `/etc/skel`, либо запустите
  `xenosfetch`.

## Лицензия

Скрипты и конфигурация проекта — MIT (см. `LICENSE`). Пакеты внутри ISO
распространяются под своими лицензиями.
