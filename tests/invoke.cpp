#include "../src/common.h"
#include <shlobj.h>
#include <wrl/client.h>
#include <chrono>
#include <cstdio>
using Microsoft::WRL::ComPtr;
using Clock=std::chrono::steady_clock;
#define VERIFY(x) if(!(x)){fprintf(stderr,"Failed at line %d\n",__LINE__);return 1;}
int wmain(int argc,wchar_t** argv) {
    VERIFY(!wcscmp(ui::strings(0x0409).command,L"Extract JPEG from RAW"))
    VERIFY(!wcscmp(ui::strings(0x0419).command,L"Извлечь JPEG из RAW"))
    VERIFY(!wcscmp(ui::strings(0x0c07).command,L"JPEG aus RAW extrahieren"))
    VERIFY(!wcscmp(ui::strings(0x0c0c).command,L"Extraire le JPEG du RAW"))
    VERIFY(!wcscmp(ui::strings(0x080a).command,L"Extraer JPEG de RAW"))
    VERIFY(!wcscmp(ui::strings(0x0411).command,L"Extract JPEG from RAW"))
    VERIFY(!wcscmp(ui::strings(0).reason,ui::strings(0x0809).reason))
    VERIFY(argc>=2 && SUCCEEDED(CoInitializeEx(nullptr,COINIT_APARTMENTTHREADED)))
    HMODULE dll=LoadLibraryW(L".\\dist\\RawCommand.dll");
    VERIFY(dll)
    auto get=reinterpret_cast<decltype(&DllGetClassObject)>(GetProcAddress(dll,"DllGetClassObject"));
    auto unload=reinterpret_cast<decltype(&DllCanUnloadNow)>(GetProcAddress(dll,"DllCanUnloadNow"));
    VERIFY(get && unload && unload()==S_OK)
    {
        ComPtr<IClassFactory> factory;
        ComPtr<IExplorerCommand> cmd;
        VERIFY(get(commandId,IID_PPV_ARGS(&factory))==S_OK)
        VERIFY(factory->CreateInstance(nullptr,IID_PPV_ARGS(&cmd))==S_OK && unload()==S_FALSE)
        std::vector<PCIDLIST_ABSOLUTE> ids;
        std::vector<std::wstring> targets;
        bool valid=true;
        for(int i=1;i<argc;++i) {
            auto id=ILCreateFromPathW(argv[i]);
            VERIFY(id)
            ids.push_back(id);
            valid&=rawPath(argv[i]);
            targets.push_back(std::wstring(argv[i],size_t(PathFindExtensionW(argv[i])-argv[i]))+L"_extracted.jpg");
        }
        ComPtr<IShellItemArray> items;
        VERIFY(SHCreateShellItemArrayFromIDLists(UINT(ids.size()),ids.data(),&items)==S_OK)
        for(auto id:ids) CoTaskMemFree(const_cast<PIDLIST_ABSOLUTE>(id));
        EXPCMDSTATE state{};
        VERIFY(cmd->GetState(items.Get(),FALSE,&state)==S_OK)
        VERIFY(state==EXPCMDSTATE(valid?ECS_ENABLED:ECS_HIDDEN))
        PWSTR title=nullptr;
        auto hr=cmd->GetTitle(items.Get(),&title);
        if(!valid) return FAILED(hr) && !title ? 0:1;
        VERIFY(hr==S_OK && title && !wcscmp(title,ui::current().command))
        CoTaskMemFree(title);
        for(auto& path:targets) {VERIFY(GetFileAttributesW(path.c_str())==INVALID_FILE_ATTRIBUTES)}
        auto start=Clock::now();
        VERIFY(cmd->Invoke(items.Get(),nullptr)==S_OK)
        auto invoked=Clock::now();
        for(auto& path:targets) {
            for(;;) {
                HANDLE f=CreateFileW(path.c_str(),GENERIC_READ,0,nullptr,OPEN_EXISTING,0,nullptr);
                if(f!=INVALID_HANDLE_VALUE){CloseHandle(f);break;}
                VERIFY(Clock::now()-start<std::chrono::seconds(15))
                Sleep(1);
            }
        }
        printf("%.3f %.3f\n",std::chrono::duration<double,std::milli>(invoked-start).count(),
            std::chrono::duration<double,std::milli>(Clock::now()-start).count());
    }
    VERIFY(unload()==S_OK)
    FreeLibrary(dll);
    CoUninitialize();
}

