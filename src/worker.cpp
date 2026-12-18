#include "common.h"
#include "orientation.h"
#include <libraw/libraw.h>
#include <thread>
#include <atomic>
#include <algorithm>
#include <filesystem>
namespace fs=std::filesystem;
using Bytes=const unsigned char*;
struct Preview {
    Bytes data{};
    DWORD size{};
    unsigned long long pixels{};
    bool portrait{};
    unsigned orientation=1;
};

// Parse markers only. Skip APP segments (which can themselves contain JPEGs),
// reject lossless sensor streams and stop at the actual end of the scan.
static Preview inspect(Bytes start,size_t length) {
    if(length<4 || start[0]!=255 || start[1]!=216) return {};
    auto end=start+length, p=start+2;
    unsigned long long pixels=0;
    bool portrait=false;
    bool scan=false;
    while(p<end) {
        if(scan) {
            p=static_cast<Bytes>(memchr(p,255,end-p));
            if(!p) break;
        }
        if(*p!=255) break;
        while(p<end && *p==255) ++p;
        if(p==end) break;
        unsigned marker=*p++;
        if(scan && (!marker || (marker>=208 && marker<=215))) continue;
        if(marker==217 && scan && pixels) return {start,DWORD(p-start),pixels,portrait};
        if(end-p<2) break;
        unsigned size=p[0]*256+p[1];
        if(size<2 || end-p<size) break;
        if(marker>=192 && marker<=194) {
            if(size<11 || p[2]!=8 || pixels) break;
            pixels=(p[3]*256ULL+p[4])*(p[5]*256ULL+p[6]);
            portrait=p[3]*256+p[4]>p[5]*256+p[6];
        }
        if(marker==218) {
            if(!pixels || size<8) break;
            scan=true;
        }
        p+=size;
    }
    return {};
}
static Preview findPreview(Bytes data,size_t size) {
    auto raw=std::make_unique<LibRaw>();
    if(raw->open_buffer(data,size)!=LIBRAW_SUCCESS) return {};
    Preview best;
    auto check=[&](INT64 offset,unsigned length) {
        if(offset<=0 || size_t(offset)>=size || !length) return;
        auto candidate=inspect(data+offset,std::min<size_t>(length,size-offset));
        if(candidate.pixels>best.pixels || (candidate.pixels==best.pixels && candidate.size>best.size))
            best=candidate;
    };
    auto& list=raw->imgdata.thumbs_list;
    for(int i=0;i<list.thumbcount && i<LIBRAW_THUMBNAIL_MAXCOUNT;++i) {
        auto& t=list.thumblist[i];
        if(t.tformat==LIBRAW_INTERNAL_THUMBNAIL_JPEG) check(t.toffset,t.tlength);
    }
    check(raw->get_internal_data_pointer()->internal_data.toffset,raw->imgdata.thumbnail.tlength);
    const auto& sizes=raw->imgdata.sizes;
    best.orientation=orientation::fromFlip(sizes.flip);
    // Some cameras store a physically rotated preview in a landscape RAW.
    if(best.orientation>=5 && sizes.width>sizes.height && best.portrait)
        best.orientation=1;
    return best;
}
static bool extract(const std::wstring& path) {
    if(!rawPath(path.c_str())) return false;
    HANDLE input=CreateFileW(path.c_str(),GENERIC_READ,FILE_SHARE_READ,nullptr,OPEN_EXISTING,0,nullptr);
    if(input==INVALID_HANDLE_VALUE) return false;
    Handle file(input,CloseHandle);
    LARGE_INTEGER size{};
    if(!GetFileSizeEx(input,&size) || size.QuadPart<16 || size.QuadPart>0x7fffffff) return false;
    Handle map(CreateFileMappingW(input,nullptr,PAGE_READONLY,0,0,nullptr),CloseHandle);
    if(!map) return false;
    View view(MapViewOfFile(map.get(),FILE_MAP_READ,0,0,0),UnmapViewOfFile);
    if(!view) return false;
    auto jpeg=findPreview(static_cast<Bytes>(view.get()),size.QuadPart);
    if(!jpeg.size) return false;
    auto edit=orientation::plan(jpeg.data,jpeg.size,jpeg.orientation);
    auto base=fs::path(path).replace_extension().wstring()+L"_extracted";
    for(unsigned i=0;i<10000;++i) {
        auto name=base+(i?L"_"+std::to_wstring(i):L"")+L".jpg";
        HANDLE out=CreateFileW(name.c_str(),GENERIC_WRITE|DELETE,0,nullptr,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,nullptr);
        if(out==INVALID_HANDLE_VALUE) {
            if(GetLastError()==ERROR_FILE_EXISTS) continue;
            return false;
        }
        Handle result(out,CloseHandle);
        auto write=[&](Bytes p,size_t length) {
            DWORD written=0;
            return !length || (WriteFile(out,p,DWORD(length),&written,nullptr) && written==length);
        };
        const size_t tail=edit.offset+edit.removed;
        if(write(jpeg.data,edit.offset) && write(edit.replacement.data(),edit.replacement.size())
           && write(jpeg.data+tail,jpeg.size-tail)) return true;
        FILE_DISPOSITION_INFO discard{TRUE};
        SetFileInformationByHandle(out,FileDispositionInfo,&discard,sizeof discard);
        return false;
    }
    return false;
}

int wmain(int argc,wchar_t** argv) try {
    SetErrorMode(SEM_FAILCRITICALERRORS|SEM_NOGPFAULTERRORBOX);
    std::vector<std::wstring> files;
    const bool shell=argc==4 && !wcscmp(argv[1],L"--section");
    if(shell) {
        Handle h(reinterpret_cast<HANDLE>(_wcstoui64(argv[2],nullptr,10)),CloseHandle);
        size_t count=_wcstoui64(argv[3],nullptr,10);
        if(count<2 || count>maxChars) return 2;
        View view(MapViewOfFile(h.get(),FILE_MAP_READ,0,0,count*sizeof(wchar_t)),UnmapViewOfFile);
        auto p=static_cast<PCWSTR>(view.get());
        if(!p || p[count-1] || p[count-2]) return 2;
        while(*p) {files.emplace_back(p); p+=files.back().size()+1;}
    } else for(int i=1;i<argc;++i) files.emplace_back(argv[i]);
    if(files.empty()) return 2;
    std::atomic<size_t> next{};
    std::vector<char> failed(files.size(),1);
    auto run=[&] {
        for(size_t i;(i=next++)<files.size();) {
            try {failed[i]=!extract(files[i]);} catch(...) {}
        }
    };
    {
        std::vector<std::jthread> pool;
        for(size_t i=1;i<std::min<size_t>(4,files.size());++i) {
            try {pool.emplace_back(run);} catch(...) {break;}
        }
        run();
    }
    auto errors=std::count(failed.begin(),failed.end(),1);
    if(errors && shell) {
        auto msg=L"Пропущено файлов: "+std::to_wstring(errors)+L" из "+std::to_wstring(files.size())+
            L". Нет доступного JPEG, ошибка чтения или записи.\n";
        int shown=0;
        for(size_t i=0;i<files.size() && shown<8;++i)
            if(failed[i]) {msg+=L"\n"+fs::path(files[i]).filename().wstring();++shown;}
        MessageBoxW(nullptr,msg.c_str(),L"Извлечь JPEG из RAW",MB_OK|MB_ICONWARNING);
    }
    return errors ? 1:0;
} catch(...) {return 2;}
