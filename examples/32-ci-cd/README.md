# №32: CI и доставка CLI

Пример использует приложение из [№31](../31-process-testing/README.md); его код не копируется. Ссылка на статью будет добавлена после публикации.

**CI** проверяет каждое изменение: workflow `ci.yml` запускается для push в main, PR в main и вручную. Матрица запускает восстановление, Release-сборку и тесты на Windows, Linux и macOS. TRX сохраняется как workflow artifact даже после ошибки тестов, если файл создан. Устаревшие запуски одной ветки или PR отменяются. Тесты запускают собранную DLL через dotnet.

**CD** доставляет проверенную версию: `release.yml` срабатывает при push тега `v*.*.*`. Этот шаблон GitHub — glob, не SemVer; отдельная проверка принимает только `vMAJOR.MINOR.PATCH` без ведущих нулей и prerelease. Тег сам по себе не гарантирует качества: release workflow повторно собирает и тестирует код тега до публикации.

Каждое задание матрицы создаёт self-contained приложение без single-file и Native AOT, передаёт версию тега в MSBuild, запускает именно опубликованный исполняемый файл и проверяет help, echo и ожидаемую ошибку fail с кодом 2. Runner и RID: `windows-2025`/x64 → `win-x64`, `ubuntu-24.04`/x64 → `linux-x64`, `macos-15`/ARM64 → `osx-arm64`. Архитектура дополнительно проверяется через `RUNNER_ARCH`. RID задаёт целевые ОС и архитектуру; использование соответствующего runner позволяет реально запустить результат.

Windows упаковывается в ZIP, Unix — в TAR.GZ с сохранением прав исполнения. Для каждого архива вычисляется SHA-256. Job публикации скачивает все workflow artifacts, проверяет точный комплект и контрольные суммы, копирует проверенные архивы и формирует `SHA256SUMS` для них. Workflow artifacts служат передачей между заданиями и хранятся ограниченное время; release assets прикрепляются к GitHub Release для пользователей.

Все jobs имеют `contents: read`; только публикация получает `contents: write`. Используется штатный `GITHUB_TOKEN`, PAT не нужен. После успешных сборок создаётся draft, загружаются файлы и draft публикуется. Перед созданием проверяются существующие релизы и черновики. Повторный запуск для существующего релиза или draft завершается ошибкой, ничего не перезаписывая. Если загрузка оборвалась, владелец должен проверить оставшийся draft и решить, удалить ли его вручную перед повторным запуском. Действия не атомарны: одновременные внешние изменения релиза или тега во время workflow требуют отдельного контроля владельца.

## Локальная проверка

Из корня в PowerShell 7, пример для Windows x64:

```powershell
dotnet restore CLIAppsCourse.slnx
dotnet build CLIAppsCourse.slnx -c Release --no-restore
dotnet test CLIAppsCourse.slnx -c Release --no-build --no-restore
dotnet publish examples/31-process-testing/MyCli/MyCli.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=false -p:PublishAot=false -p:Version=1.0.0 -o ./publish
./examples/32-ci-cd/smoke.ps1 -Executable ./publish/mycli.exe
./examples/32-ci-cd/package.ps1 -PublishDir ./publish -OutputDir ./dist -Rid win-x64 -Tag v1.0.0
Get-FileHash ./dist/mycli-v1.0.0-win-x64.zip -Algorithm SHA256
Get-Content ./dist/mycli-v1.0.0-win-x64.zip.sha256
```

Для Linux или macOS выберите соответствующий RID и `./publish/mycli`. Скрипт упаковки откажется перезаписывать существующий архив; используйте новый каталог для повторного прогона. Для проверки набора всех трёх архивов расположите каждую пару архив/sha256 в каталоге `artifacts/release-<RID>/`, затем выполните:

```powershell
./examples/32-ci-cd/verify.ps1 -ArtifactsDir ./artifacts -Tag v1.0.0 -OutputDir ./release-assets
```

## Выпуск владельцем

После проверки изменений, коммита, слияния и успешного CI владелец сам выбирает новую стабильную версию, создаёт и отправляет тег на нужном коммите:

```powershell
git tag -a v1.0.0 -m "Release v1.0.0"
git push origin v1.0.0
```

Пример версии иллюстративен; не переиспользуйте существующий тег. Workflow не публикует NuGet-пакеты. Native AOT требует отдельной проверки инструментов и совместимости и здесь не включён.
