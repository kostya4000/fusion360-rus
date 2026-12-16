# Fusion 360 — русская локализация (`ru-RU`)

Неофициальный русификатор интерфейса **Autodesk Fusion 360** для **Windows** и
**Linux (Wine / Proton)**.

Fusion 360 официально не поддерживает русский язык, но его внутренний код знает
локаль `ru-RU`. Этот проект добавляет русский язык **отдельным пунктом** в список
языков — английский и остальные языки не заменяются, оригинальные файлы Autodesk
не изменяются. Устанавливаются только новые каталоги `ru-RU`.

> Перевод машинный (около 39 800 из 40 750 строк интерфейса). HTML-теги,
> плейсхолдеры `%1%`, `{...}`, URL и переносы строк проверены на сохранность, но
> отдельные термины могут быть неточными. Пустые строки, аббревиатуры и строки с
> нестандартной разметкой остаются на английском.

---

## Установка на Windows

1. **Полностью закройте Fusion 360** (установщик проверяет, что процесс
   `Fusion360.exe` не запущен).
2. Скачайте репозиторий (кнопка **Code → Download ZIP** и распакуйте) или
   склонируйте его:
   ```powershell
   git clone https://github.com/kostya4000/fusion360-rus.git
   cd fusion360-rus
   ```
3. Запустите установщик:
   - **двойным кликом** по `install-windows.cmd` (рекомендуется), или
   - из PowerShell:
     ```powershell
     powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
     ```
   Скрипт сам найдёт актуальную установку Fusion в
   `%LOCALAPPDATA%\Autodesk\webdeploy\production\<версия>` и скопирует туда
   файлы `ru-RU`.
4. Если установка Fusion находится в нестандартном месте или скрипт её не нашёл,
   укажите папку версии явно:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Root "$env:LOCALAPPDATA\Autodesk\webdeploy\production\<id>"
   ```
   Для установки в защищённую папку (например, `Program Files`) запустите
   PowerShell от имени администратора.
5. Запустите Fusion 360, откройте **Preferences → General → Language**,
   выберите **Russian | Русский** (или **Русский | Русский**) и перезапустите
   Fusion.

**Удаление (Windows):**
```powershell
# двойным кликом по uninstall-windows.cmd или:
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Uninstall
```

---

## Установка на Linux (Wine / Proton)

Fusion 360 под Linux запускается через Wine (в этом репозитории установщик
рассчитан на Wine-префикс, в том числе на `launch-fusion.sh`).

1. **Полностью закройте Fusion 360**.
2. Склонируйте репозиторий и запустите установщик:
   ```bash
   git clone https://github.com/kostya4000/fusion360-rus.git
   cd fusion360-rus
   ./install-linux.sh
   ```
   Если файл не запускается как исполняемый: `bash install-linux.sh`.
3. Скрипт автоматически ищет Fusion в типичных Wine-префиксах:
   - `~/fusion-wine`
   - `~/.fusion360-ubuntu/prefix`
   - `~/.wine`
   - `~/.autodesk_fusion/protonprefix/pfx`
   - `$WINEPREFIX`

   Если префикс нестандартный, укажите его явно:
   ```bash
   ./install-linux.sh --prefix "$HOME/my-wine-prefix"
   ```
   или напрямую папку версии Fusion:
   ```bash
   ./install-linux.sh --root "$HOME/fusion-wine/drive_c/Program Files/Autodesk/webdeploy/production/<id>"
   ```
4. Запустите Fusion (например, `~/launch-fusion.sh`), откройте
   **Preferences → General → Language**, выберите **Russian | Русский**
   (или **Русский | Русский**) и перезапустите Fusion.

**Удаление (Linux):**
```bash
./install-linux.sh --uninstall
# если автопоиск не сработал — с теми же --prefix или --root:
./install-linux.sh --uninstall --prefix "$HOME/fusion-wine"
```

---

## После обновления Fusion 360

Fusion при обновлении создаёт новую папку версии
`production\<новый-id>`, в которой нет `ru-RU`. Просто **запустите установщик
ещё раз** — файлы локализации уже есть в репозитории, интернет для установки не
нужен:

- Windows: `install-windows.cmd`
- Linux: `./install-linux.sh`

Установщик сам найдёт новую версию Fusion и скопирует файлы в неё.

---

## Что именно копируется

В папку установленной версии Fusion
(`.../Autodesk/webdeploy/production/<id>/`) добавляются:

| Путь | Назначение |
|---|---|
| `StringTable/ru-RU/*.xml` | Основной перевод интерфейса (141 XML-файл) |
| `ru-RU/` | Qt-переводы (копия `en-US` как fallback, если каталога ещё нет) |
| `Neutron/UI/Base/Resources/Walkthrough/Configs/Strings/ru-RU/resources.json` | Строки обучающего тура |
| `Applications/CAM360/translations/russian_ru.xml` | Локализация CAM360 (если есть каталог `translations`) |

При удалении эти каталоги и файл `russian_ru.xml` удаляются. Остальные файлы
Fusion не затрагиваются.

---

## Если русского нет в списке языков

1. Убедитесь, что Fusion был **полностью закрыт** при установке.
2. Посмотрите путь, который вывел установщик, и проверьте, что это актуальная
   папка версии Fusion (рядом с `Fusion360.exe`). Если Fusion обновился —
   запустите установщик ещё раз.
3. Полностью перезапустите Fusion (не просто закройте окно).
4. Если пункт **Russian | Русский** всё равно не появился — создайте
   [issue](https://github.com/kostya4000/fusion360-rus/issues) и укажите версию
   Fusion, ОС и путь установки (вывод установщика).

---

## Отказ от ответственности

Неофициальный проект, не связан с Autodesk и не одобрен Autodesk. Fusion 360 —
проприетарное ПО Autodesk; используйте его только при наличии действующей
лицензии. Перевод предоставляется «как есть», без гарантий; перед установкой
можно сохранить резервную копию или в любой момент удалить локализацию
установщиком.

---

## English (brief)

Unofficial Russian (`ru-RU`) localization for Autodesk Fusion 360 on Windows and
Linux (Wine/Proton). It adds a separate Russian language entry and leaves all
original Autodesk files untouched.

- **Windows:** close Fusion, run `install-windows.cmd` (or
  `powershell -ExecutionPolicy Bypass -File .\install-windows.ps1`; pass `-Root
  "<path-to-production\version-dir>"` if auto-detection fails). Restart Fusion and
  choose **Russian | Русский** in Preferences → General → Language, then restart
  again. Uninstall: `uninstall-windows.cmd`.
- **Linux (Wine):** close Fusion, run `./install-linux.sh` (auto-detects
  `~/fusion-wine`, `~/.fusion360-ubuntu/prefix`, `~/.wine`, `$WINEPREFIX`, etc.;
  use `--prefix` or `--root` if needed). Restart Fusion and choose
  **Russian | Русский** in Preferences → General → Language, then restart again.
  Uninstall: `./install-linux.sh --uninstall`.
- **After a Fusion update:** run the installer again; it will find the new
  version folder automatically.
