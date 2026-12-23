#pragma once
#include <windows.h>

namespace ui {
struct Strings {
    PCWSTR command;
    PCWSTR skipped;
    PCWSTR of;
    PCWSTR reason;
};

inline constexpr Strings strings(LANGID language) noexcept {
    switch(PRIMARYLANGID(language)) {
    case LANG_RUSSIAN:
        return {L"Извлечь JPEG из RAW", L"Пропущено файлов: ", L" из ",
                L"Нет доступного JPEG или не удалось прочитать или записать файл."};
    case LANG_GERMAN:
        return {L"JPEG aus RAW extrahieren", L"Übersprungene Dateien: ", L" von ",
                L"Kein JPEG verfügbar oder Fehler beim Lesen oder Schreiben der Datei."};
    case LANG_FRENCH:
        return {L"Extraire le JPEG du RAW", L"Fichiers ignorés : ", L" sur ",
                L"Aucun JPEG disponible ou erreur de lecture ou d’écriture du fichier."};
    case LANG_SPANISH:
        return {L"Extraer JPEG de RAW", L"Archivos omitidos: ", L" de ",
                L"No hay un JPEG disponible o se produjo un error al leer o escribir el archivo."};
    default:
        return {L"Extract JPEG from RAW", L"Files skipped: ", L" of ",
                L"No JPEG was available, or the file could not be read or written."};
    }
}
inline Strings current() noexcept { return strings(GetUserDefaultUILanguage()); }
}
