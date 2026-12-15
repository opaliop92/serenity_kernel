# POCO C71 (`serenity`) — Сборка стокового GKI-ядра `5.15.194-android13-8`

## Информация об устройстве
- **Модель:** POCO C71 (`25028PC03G`, кодовое имя `serenity`)
- **Процессор:** Unisoc T7250 (`UMS9230E`)
- **ОС:** Android 15 (`A15.0.32.0.VGWMIXM`)
- **Стоковое ядро:** `5.15.194-android13-8-00019-gf4321180a397-ab15212794` (AOSP Clang 14.0.7 `r450784e`)
- **Формат `boot_a`:** Android Boot Image Header v4, несжатый ARM64 `Image` (~41–45 МБ)
- **Вендорные модули:** `/vendor_dlkm/lib/modules/*.ko` (`vermagic: 5.15.194 SMP preempt mod_unload modversions aarch64`)
- **Конфиг с телефона:** сохранён в `device_info/config.gz` и распакован в `device_info/phone.config`

> Все драйверы процессора Unisoc и периферии загружаются как внешние `.ko`-модули из `vendor_boot` / `vendor_dlkm`. В `build.sh` отключён `CONFIG_TRIM_UNUSED_KSYMS`, чтобы все KMI-символы остались экспортированы и родные модули телефона загрузились без ошибок.

---

## Способ 1: Сборка локально на ПК (Linux / Ubuntu / WSL2)

> **Важно:** сборка Linux-ядра должна выполняться в **Linux-окружении** (Ubuntu / Debian или WSL2 на регистрозависимой файловой системе, например внутри `~/serenity_kernel`, а не на `/mnt/c` или `/mnt/d`).

### Требования к ПК
- **Диск:** ~15–20 ГБ свободного места
- **ОЗУ (выбор `LTO_MODE`):**
  - `LTO_MODE=none` — от **4–8 ГБ ОЗУ** (быстрее всего, меньше всего памяти)
  - `LTO_MODE=thin` — от **12–16 ГБ ОЗУ** (рекомендуется)
  - `LTO_MODE=full` — от **24+ ГБ ОЗУ** (как в заводской сборке Google)

### Пошаговая инструкция
1. Клонируйте репозиторий в Linux (в домашнюю папку `~`):
   ```bash
   git clone https://github.com/opaliop92/serenity_kernel.git ~/serenity_kernel
   cd ~/serenity_kernel
   chmod +x build.sh build_local.sh
   ```
2. При первом запуске установите зависимости и запустите сборку (скрипт сам скачает AOSP Clang `r450784e`, исходники `android13-5.15.194_r00` и соберёт ядро):
   ```bash
   # Для ПК с 12–16+ ГБ ОЗУ (ThinLTO):
   ./build_local.sh --install-deps

   # Для ПК с 8 ГБ ОЗУ (без LTO, чтобы не упереться в память):
   LTO_MODE=none ./build_local.sh --install-deps
   ```
3. При повторных сборках флаг `--install-deps` больше не нужен — Clang и исходники переиспользуются:
   ```bash
   ./build_local.sh
   # или с ограничением потоков:
   JOBS=2 LTO_MODE=none ./build_local.sh
   ```
4. Готовые файлы появятся в папке `dist/`:
   - `dist/Image` — готовый несжатый образ ядра
   - `dist/kernel.config`, `dist/vmlinux.symvers`, `dist/System.map`, `dist/Image.sha256`

---

## Способ 2: Сборка в облаке через GitHub Actions
1. Откройте вкладку **Actions** → **Build POCO C71 (serenity) Stock GKI Kernel 5.15.194**.
2. Нажмите **Run workflow** (ветка `main`, параметры по умолчанию: `android13-5.15.194_r00`, `thin`, `-android13-8`).
3. После завершения (~15–25 мин) скачайте архив `serenity-stock-gki-...` из раздела **Artifacts**.

---

## Упаковка `Image` в `boot_new.img` (Windows / Linux)
Чтобы собрать готовый `boot_new.img` на базе дампа вашего `boot_a` (без прошивки):

1. Снимите бэкап `boot_a` с телефона (нужен ADB с root):
   ```bash
   adb shell "su -c 'dd if=/dev/block/by-name/boot_a of=/data/local/tmp/boot_a_stock.img bs=1M && chmod 644 /data/local/tmp/boot_a_stock.img'"
   adb pull /data/local/tmp/boot_a_stock.img device_info/boot_a_stock.img
   adb shell "rm -f /data/local/tmp/boot_a_stock.img"
   ```
2. Упакуйте новый `Image` в `dist/boot_new.img`:
   ```bash
   python3 repack_boot.py \
     --stock-boot device_info/boot_a_stock.img \
     --image dist/Image \
     --output dist/boot_new.img
   ```
3. *(Опционально)* Прошивка вручную в `fastboot` (при необходимости отката прошейте `boot_a_stock.img`):
   ```bash
   fastboot flash boot_a dist/boot_new.img
   fastboot reboot
   ```

*(ВЫ ДЕЛАЕТЕ ВСЁ НА СВОЙ СТРАХ И РИСК!!)*
*(Автор не несёт ответственность за ваше устройство.)*
