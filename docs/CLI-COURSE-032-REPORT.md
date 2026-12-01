# CLI-COURSE-032: отчёт

## Реализовано

- CI: push и PR в main, ручной запуск, матрица Windows/Linux/macOS, восстановление, Release-сборка, тесты и TRX artifact. Устаревшие запуски одной ветки или PR отменяются.
- Release: проверка стабильного тега vMAJOR.MINOR.PATCH, сборка и тесты кода тега, self-contained публикация без single-file и Native AOT, проверка исполняемого файла, архивы и SHA-256.
- Публикация ожидает все задания матрицы, проверяет три архива и контрольные суммы, повторно проверяет скопированные файлы, создаёт draft, загружает файлы и публикует его. Существующий release или draft блокирует повторное создание.
- Используется GITHUB_TOKEN с contents: read; contents: write только у job релиза. NuGet-публикации нет.

## Версии и runners

- actions/checkout v7.0.1, actions/setup-dotnet v6.1.0, actions/upload-artifact v7.0.2, actions/download-artifact v8.0.2.
- windows-2025 (X64, win-x64), ubuntu-24.04 (X64, linux-x64), macos-15 (ARM64, osx-arm64). В release проверяется RUNNER_ARCH.
- .NET SDK 10.0.x; локально использовался SDK 10.0.404.

## Локальные проверки

- dotnet restore и dotnet build CLIAppsCourse.slnx -c Release --no-restore: успешно, 0 предупреждений и ошибок.
- dotnet test CLIAppsCourse.slnx -c Release --no-build --no-restore: 13 пройдено, 0 ошибок, 0 пропусков; TRX создан.
- Self-contained publish win-x64 с Version=1.0.0: успешно; smoke.ps1 проверил help, echo и fail на опубликованном mycli.exe.
- ZIP создан, наличие mycli.exe проверено, SHA-256 совпал с файлом контрольной суммы.
- verify.ps1 проверен на трёх искусственных файлах и контрольных суммах; повреждённый файл отклонён. Это не проверка Linux/macOS архивов.
- YAML разобран PyYAML с BaseLoader, скрипты разобраны парсером PowerShell; выражение версий проверено на допустимых и недопустимых примерах. actionlint не установлен, поэтому семантическая проверка Actions им не выполнялась.

## Проверить после push

- CI и TRX на всех трёх GitHub-hosted runners.
- На безопасном тестовом теге: матричную публикацию и запуск каждого исполняемого файла, структуру ZIP/TAR.GZ, исполняемые права после распаковки, проверку SHA-256, draft и состав release assets.
- Повторный запуск, обработку существующего release/draft и поведение после прерванной загрузки. Создание и отправку тега выполняет владелец.

## Ограничения

GitHub Actions, Linux, macOS и GitHub Release фактически не запускались; Native AOT не проверялся. Артефакты self-contained увеличивают объём загрузок. Между проверкой существования релиза и созданием есть возможность внешней гонки; workflow сериализует собственные запуски для одного тега, но не контролирует ручные внешние изменения. Тег необходимо защищать от перемещения во время выпуска.

Предложенный коммит: ci: add cross-platform CLI build and release workflows.
