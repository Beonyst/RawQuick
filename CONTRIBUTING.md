# Участие в RawQuick

1. Для ошибок и предложений используйте [Issues](https://github.com/Beonyst/RawQuick/issues/new/choose). Об уязвимостях сообщайте [приватно](SECURITY.md).
2. Создайте ветку от main в своём форке. Ограничьте PR одной задачей. Инструкции по [сборке и проверке](README.md#сборка) приведены в README.
3. При изменении списка RAW синхронизируйте src/common.h, package/AppxManifest.xml и tests/bench.py. Проверьте одиночное, групповое и смешанное выделение. Для изменений установщика проверьте установку и удаление в отдельной Windows 11.
4. Обновите обе версии README. Укажите версию Windows и фактически выполненные проверки. Не добавляйте фотографии, ключи подписи, личные пути или продукты сборки.

## Contributing

Branch from main in your fork. Keep each PR focused and follow the [build instructions](README.en.md#build). Keep file filters, package registrations and test extensions in sync. Document checks and untested cases, update both READMEs and exclude photos, credentials and generated files. Use [private reporting](SECURITY.md) for security issues.
