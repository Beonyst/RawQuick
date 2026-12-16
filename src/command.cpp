#include "common.h"
#include <shobjidl.h>
#include <wrl/client.h>
#include <atomic>
using Microsoft::WRL::ComPtr;
extern "C" IMAGE_DOS_HEADER __ImageBase;
static std::atomic<long> live{};

template<class Interface> struct Object : Interface {
    std::atomic<ULONG> refs{1};
    Object(){ ++live; }
    virtual ~Object(){ --live; }
    ULONG STDMETHODCALLTYPE AddRef() override { return ++refs; }
    ULONG STDMETHODCALLTYPE Release() override {
        auto n = --refs;
        if(!n) delete this;
        return n;
    }
    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID id, void** out) override {
        if(!out) return E_POINTER;
        *out = nullptr;
        if(id!=IID_IUnknown && id!=__uuidof(Interface)) return E_NOINTERFACE;
        *out = static_cast<Interface*>(this);
        AddRef();
        return S_OK;
    }
};

static HRESULT selection(IShellItemArray* items, std::wstring* paths=nullptr) noexcept try {
    DWORD count=0;
    if(!items || FAILED(items->GetCount(&count)) || !count) return S_FALSE;
    for(DWORD i=0;i<count;++i) {
        ComPtr<IShellItem> item;
        SFGAOF attrs{};
        if(FAILED(items->GetItemAt(i,&item)) || !item ||
           FAILED(item->GetAttributes(SFGAO_FILESYSTEM|SFGAO_FOLDER,&attrs)) ||
           !(attrs&SFGAO_FILESYSTEM) || (attrs&SFGAO_FOLDER)) return S_FALSE;
        PWSTR p=nullptr;
        HRESULT hr=item->GetDisplayName(SIGDN_FILESYSPATH,&p);
        std::unique_ptr<wchar_t,decltype(&CoTaskMemFree)> guard(p,CoTaskMemFree);
        if(FAILED(hr) || !p || !rawPath(p)) return S_FALSE;
        if(paths) {
            paths->append(p).push_back(0);
            if(paths->size()>=maxChars) return HRESULT_FROM_WIN32(ERROR_BUFFER_OVERFLOW);
        }
    }
    return S_OK;
} catch(...) {return E_FAIL;}

// A private inherited section carries UTF-16 paths, including selections >32K.
static HRESULT launch(const std::wstring& paths) {
    std::wstring exe(32768,0);
    DWORD n=GetModuleFileNameW(reinterpret_cast<HMODULE>(&__ImageBase),exe.data(),DWORD(exe.size()));
    if(!n || n>=exe.size()) return E_FAIL;
    exe.resize(n);
    exe.resize(exe.rfind(L'\\')+1);
    exe+=L"RawWorker.exe";
    SECURITY_ATTRIBUTES sa{sizeof(sa),nullptr,TRUE};
    DWORD bytes=DWORD((paths.size()+1)*sizeof(wchar_t));
    Handle section(CreateFileMappingW(INVALID_HANDLE_VALUE,&sa,PAGE_READWRITE,0,bytes,nullptr),CloseHandle);
    if(!section) return HRESULT_FROM_WIN32(GetLastError());
    View view(MapViewOfFile(section.get(),FILE_MAP_WRITE,0,0,bytes),UnmapViewOfFile);
    if(!view) return HRESULT_FROM_WIN32(GetLastError());
    memcpy(view.get(),paths.c_str(),bytes);
    HANDLE h=section.get();
    auto cmd=L"\""+exe+L"\" --section "+std::to_wstring(reinterpret_cast<UINT_PTR>(h))+L" "+std::to_wstring(paths.size()+1);
    SIZE_T size=0;
    InitializeProcThreadAttributeList(nullptr,1,0,&size);
    std::vector<BYTE> storage(size);
    auto list=reinterpret_cast<LPPROC_THREAD_ATTRIBUTE_LIST>(storage.data());
    if(!InitializeProcThreadAttributeList(list,1,0,&size)) return HRESULT_FROM_WIN32(GetLastError());
    std::unique_ptr<_PROC_THREAD_ATTRIBUTE_LIST,decltype(&DeleteProcThreadAttributeList)> cleanup(list,DeleteProcThreadAttributeList);
    if(!UpdateProcThreadAttribute(list,0,PROC_THREAD_ATTRIBUTE_HANDLE_LIST,&h,sizeof h,nullptr,nullptr))
        return HRESULT_FROM_WIN32(GetLastError());
    STARTUPINFOEXW si{};
    si.StartupInfo.cb=sizeof(si);
    si.lpAttributeList=list;
    PROCESS_INFORMATION pi{};
    if(!CreateProcessW(exe.c_str(),cmd.data(),nullptr,nullptr,TRUE,EXTENDED_STARTUPINFO_PRESENT|CREATE_NO_WINDOW,
                       nullptr,nullptr,&si.StartupInfo,&pi)) return HRESULT_FROM_WIN32(GetLastError());
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return S_OK;
}

struct Command final : Object<IExplorerCommand> {
    HRESULT STDMETHODCALLTYPE GetTitle(IShellItemArray* a,PWSTR* p) override {
        if(!p) return E_POINTER;
        *p=nullptr;
        return selection(a)==S_OK ? SHStrDupW(L"Извлечь JPEG из RAW",p) : E_FAIL;
    }
    HRESULT STDMETHODCALLTYPE GetState(IShellItemArray* a,BOOL,EXPCMDSTATE* s) override {
        if(!s) return E_POINTER;
        *s=selection(a)==S_OK ? ECS_ENABLED : ECS_HIDDEN;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE Invoke(IShellItemArray* a,IBindCtx*) override try {
        std::wstring paths;
        HRESULT hr=selection(a,&paths);
        return hr==S_OK ? launch(paths) : hr;
    } catch(...) {return E_FAIL;}
    HRESULT STDMETHODCALLTYPE GetIcon(IShellItemArray*,PWSTR* p) override {if(p)*p=nullptr;return E_NOTIMPL;}
    HRESULT STDMETHODCALLTYPE GetToolTip(IShellItemArray*,PWSTR* p) override {if(p)*p=nullptr;return E_NOTIMPL;}
    HRESULT STDMETHODCALLTYPE GetCanonicalName(GUID* p) override {if(!p)return E_POINTER;*p=commandId;return S_OK;}
    HRESULT STDMETHODCALLTYPE GetFlags(EXPCMDFLAGS* p) override {if(!p)return E_POINTER;*p=ECF_DEFAULT;return S_OK;}
    HRESULT STDMETHODCALLTYPE EnumSubCommands(IEnumExplorerCommand** p) override {if(p)*p=nullptr;return E_NOTIMPL;}
};
template<class T> HRESULT create(REFIID id,void** out) noexcept {
    if(!out) return E_POINTER;
    *out=nullptr;
    auto obj=new(std::nothrow) T;
    if(!obj) return E_OUTOFMEMORY;
    auto hr=obj->QueryInterface(id,out);
    obj->Release();
    return hr;
}
struct Factory final : Object<IClassFactory> {
    HRESULT STDMETHODCALLTYPE CreateInstance(IUnknown* outer,REFIID id,void** out) override {
        return outer ? CLASS_E_NOAGGREGATION : create<Command>(id,out);
    }
    HRESULT STDMETHODCALLTYPE LockServer(BOOL lock) override {live+=lock?1:-1;return S_OK;}
};
extern "C" HRESULT WINAPI DllGetClassObject(REFCLSID c,REFIID id,void** out) {
    return c==commandId ? create<Factory>(id,out) : CLASS_E_CLASSNOTAVAILABLE;
}
extern "C" HRESULT WINAPI DllCanUnloadNow(){return live ? S_FALSE:S_OK;}

