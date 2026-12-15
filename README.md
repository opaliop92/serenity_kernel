# POCO C71 (`serenity`) — Сборка стокового GKI-ядра `5.15.194-android13-8`

## Информация об устройстве
- **Модель:** POCO C71 (`25028PC03G`, кодовое имя `serenity`)
- **Процессор:** Unisoc T7250 (`UMS9230E`)
- **ОС:** Android 15 (`A15.0.32.0.VGWMIXM`)
- **Стоковое ядро:** `5.15.194-android13-8-00019-gf4321180a397-ab15212794` (AOSP Clang 14.0.7 `r450784e`, Full LTO)
- **Формат `boot_a`:** Android Boot Image Header v4, несжатый ARM64 `Image` (~45.4 МБ)
- **Вендорные модули:** `/vendor_dlkm/lib/modules/*.ko` (`vermagic: 5.15.194 SMP preempt mod_unload modversions aarch64`)
- **Конфиг с телефона:** сохранён в `device_info/config.gz` и распакован в `device_info/phone.config`

> Все драйверы процессора Unisoc и периферии загружаются как внешние `.ko`-модули из `vendor_boot` / `vendor_dlkm`. В `build.sh` отключён `CONFIG_TRIM_UNUSED_KSYMS`, чтобы все KMI-символы остались экспортированы и родные модули телефона загрузились без ошибок.

## Как собрать ядро через GitHub Actions
1. Создайте новый репозиторий на GitHub (публичный или приватный), например `serenity-kernel`.
2. Из папки `d:\mods\serenity_kernel` отправьте проект в репозиторий:
   ```powershell
   git remote add origin https://github.com/<ВАШ_ЛОГИН>/serenity-kernel.git
   git push -u origin main
   ```
3. Откройте вкладку **Actions** в репозитории на GitHub → выберите **Build POCO C71 (serenity) Stock GKI Kernel 5.15.194** → нажмите **Run workflow**:
   - `kernel_ref`: `android13-5.15.194_r00` (точное совпадение со стоковой версией `5.15.194`)
   - `lto_mode`: `full` (как в стоке, сборка ~20–30 мин) или `thin` (быстрее, ~10–15 мин)
   - `localversion`: `-android13-8`
4. После завершения сборки скачайте артефакт `serenity-stock-gki-...` со страницы запуска — внутри будут:
   - `Image` — готовый несжатый образ ядра для упаковки в `boot.img` (Header v4)
   - `kernel.config` — итоговый `.config`
   - `Module.symvers`, `System.map`, `Image.sha256`

*(ВЫ ДЕЛАЕТЕ ВСЁ НА СвОЙ СТРАХ И РИКС!!)*
*(Автор не несёт ответственность за ваше устройста.)*
