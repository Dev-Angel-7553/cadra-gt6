# Cadra GT6

Независимый форк [iDroid](https://github.com/tiann/iDroid) для Realme GT 6 Global (RMX3851). Он запускает пользовательское пространство iOS через ikernel на Android ARM64. Первый этап опирался на upstream 79278cf. Интеграция v0.3 и изменений до bf5d205 проходит через [PR #1](https://github.com/Dev-Angel-7553/cadra-gt6/pull/1). Apple IPSW загружается отдельно. Код iDroid распространяется под GPL-3.0-or-later. Правила оригинального имени и изображения приведены в [TRADEMARKS.md](TRADEMARKS.md).

[Скачать тестовый APK Cadra GT6](https://github.com/Dev-Angel-7553/cadra-gt6/releases/download/gt6-test-20261210.1/cadra-gt6-2ab97e6.apk) · [Примечания к сборке и контрольная сумма](https://github.com/Dev-Angel-7553/cadra-gt6/releases/tag/gt6-test-20261210.1)

**Тестовый код и скрипты находятся в [gt6-dev](https://github.com/Dev-Angel-7553/cadra-gt6/tree/gt6-dev).** Ветка main содержит процесс сборки, правила синхронизации и документацию. Перенос изменений приложения в стабильную ветку требует проверки на RMX3851.

В Android у Cadra GT6 собственный пакет `dev.cadra.gt6`, значок, экран запуска и адреса каналов дисплея и ввода. Оригинальный iDroid можно оставить установленным. У каждого приложения собственные данные. В меню долгого нажатия на значок откройте **Settings → Graphics** для выбора автоматического рендеринга или CPU и ограничения частоты композитора на следующий запуск гостя.

| Задача | Документ |
| --- | --- |
| Установка для теста, сбор диагностических данных, возврат к оригиналу | [TESTING.md](TESTING.md) |
| Сборка APK и подпись | [BUILD.md](BUILD.md) |
| Целевой телефон и параметры тестов | [DEVICE_GT6.md](DEVICE_GT6.md), [PERFORMANCE.md](PERFORMANCE.md) |
| История, ограничения и следующие изменения | [CHANGELOG.md](CHANGELOG.md), [KNOWN_ISSUES.md](KNOWN_ISSUES.md), [ROADMAP.md](ROADMAP.md) |
| Синхронизация и правила разработки | [UPSTREAM_SYNC.md](UPSTREAM_SYNC.md), [AGENTS.md](AGENTS.md) |
| Описание архитектуры автора оригинала | [README-UPSTREAM.md](README-UPSTREAM.md), [gpu/README.md](gpu/README.md) |
