# Участие в RawQuick

<a id="russian"></a>

**Русский** · [English](#english)

1. Для ошибок и предложений используйте [Issues](https://github.com/Beonyst/RawQuick/issues/new/choose). Об уязвимостях сообщайте [приватно](SECURITY.md).
2. Создайте ветку от `main` в своём форке. Ограничьте PR одной задачей. Инструкции по [сборке и проверке](README.md#сборка) приведены в README.
3. При изменении списка RAW синхронизируйте `src/common.h`, `package/AppxManifest.xml` и `tests/bench.py`. Проверьте одиночное, групповое и смешанное выделение. Для изменений установщика проверьте установку и удаление на отдельной системе с Windows 11.
4. Обновите оба языковых раздела README. Укажите версию Windows и фактически выполненные проверки. Не добавляйте фотографии, ключи подписи, личные пути или продукты сборки.

---

<a id="english"></a>

[Русский](#russian) · **English**

## Contributing to RawQuick

1. Use [Issues](https://github.com/Beonyst/RawQuick/issues/new/choose) for bug reports and feature requests. Report vulnerabilities [privately](SECURITY.md).
2. In your fork, create a branch from `main`. Keep each pull request focused on one task. Follow the [build and test instructions](README.md#build) in the README.
3. When changing the supported RAW formats, update `src/common.h`, `package/AppxManifest.xml` and `tests/bench.py` together. Test single-file, multi-file and mixed selections. For installer changes, test installation and removal on a separate Windows 11 system.
4. Update both language sections of the README. Include the Windows version and list the checks you ran. Keep photos, signing keys, personal paths and build artifacts out of the repository.
