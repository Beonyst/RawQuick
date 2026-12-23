#pragma once
#define NOMINMAX
#include <windows.h>
#include <string>
#include <vector>
#include <memory>
#include <shlwapi.h>
#include "language.h"

inline constexpr GUID commandId = {0x36f53a2b,0x5228,0x4ea2,{0xb7,0x38,0xce,0x56,0x8c,0x34,0x99,0x2a}};
using Handle = std::unique_ptr<void, decltype(&CloseHandle)>;
using View = std::unique_ptr<void, decltype(&UnmapViewOfFile)>;
inline bool rawPath(PCWSTR path) {
    auto ext = PathFindExtensionW(path);
    for(auto e : {L".cr2",L".cr3",L".nef",L".arw",L".dng",L".orf",L".raf",L".rw2",L".pef"})
        if (!_wcsicmp(ext,e)) return true;
    return false;
}
inline constexpr size_t maxChars = 16*1024*1024;
