#pragma once
#include <cstdint>
#include <cstring>
#include <vector>

namespace orientation {
using Byte = unsigned char;
using Bytes = const Byte*;

// LibRaw uses dcraw's three flip bits, not TIFF tag values.
inline unsigned fromFlip(int flip) {
    constexpr unsigned exif[] = {1,2,4,3,5,8,6,7};
    return flip >= 0 && flip < 8 ? exif[flip] : 1;
}

// Replace a single byte range of the JPEG. The compressed scan stays mapped.
struct Edit {
    size_t offset{}, removed{};
    std::vector<Byte> replacement;
};

inline Edit updateExif(Bytes segment, size_t length, size_t offset, unsigned value) {
    // segment includes FF E1, the 2-byte length and "Exif\0\0".
    constexpr size_t header=10;
    if(length<header+8) return {};
    const auto t=segment+header;
    const size_t size=length-header;
    const bool little=t[0]=='I' && t[1]=='I';
    if(!little && !(t[0]=='M' && t[1]=='M')) return {};
    auto read=[&](Bytes p, unsigned n) {
        uint32_t v=0;
        for(unsigned i=0;i<n;++i) v=(v<<8)|p[little?n-1-i:i];
        return v;
    };
    auto put=[&](Byte* p, unsigned n, uint32_t v) {
        for(unsigned i=0;i<n;++i) {p[little?i:n-1-i]=Byte(v); v>>=8;}
    };
    if(read(t+2,2)!=42) return {};
    const size_t dir=read(t+4,4);
    if(dir<8 || dir>size || size-dir<6) return {};
    const size_t count=read(t+dir,2);
    if(count>(size-dir-6)/12) return {};
    size_t insert=count;
    for(size_t i=0;i<count;++i) {
        const auto entry=t+dir+2+i*12;
        const auto tag=read(entry,2);
        if(tag>274 && insert==count) insert=i;
        if(tag!=274) continue;
        if(read(entry+2,2)!=3 || read(entry+4,4)!=1) return {};
        const auto existing=read(entry+8,2);
        // A non-trivial JPEG orientation is specific to this preview.
        if(existing>=2 && existing<=8) return {};
        Edit edit{offset+size_t(entry+8-segment),2,{0,0}};
        put(edit.replacement.data(),2,value);
        return edit;
    }

    // Append a new IFD0 rather than moving MakerNotes or thumbnail offsets.
    const size_t next=size+(size%2);
    const size_t total=header+next+6+(count+1)*12;
    if(total-2>65535) return {};
    Edit edit{offset,length,{}};
    auto& bytes=edit.replacement;
    bytes.resize(total);
    std::memcpy(bytes.data(),segment,length);
    bytes[2]=Byte((total-2)>>8);
    bytes[3]=Byte(total-2);
    Byte* base=bytes.data()+header;
    put(base+4,4,uint32_t(next));
    put(base+next,2,uint32_t(count+1));
    Byte* entries=base+next+2;
    std::memcpy(entries,t+dir+2,insert*12);
    Byte* added=entries+insert*12;
    put(added,2,274);
    put(added+2,2,3);
    put(added+4,4,1);
    put(added+8,2,value);
    std::memcpy(added+12,t+dir+2+insert*12,(count-insert)*12+4);
    return edit;
}

inline Edit plan(Bytes jpeg, size_t length, unsigned value) {
    if(value<2 || value>8 || length<4) return {};
    size_t insert=2;
    for(size_t i=2;i+4<=length;) {
        if(jpeg[i]!=0xff) return {};
        if(jpeg[i+1]==0xff){++i;continue;}
        const unsigned marker=jpeg[i+1];
        if(marker==0xda) break;
        const size_t n=2+256u*jpeg[i+2]+jpeg[i+3];
        if(n<4 || n>length-i) return {};
        if(marker==0xe0 && i==insert) insert+=n;
        if(marker==0xe1 && n>=10 && !std::memcmp(jpeg+i+4,"Exif\0\0",6))
            return updateExif(jpeg+i,n,i,value);
        i+=n;
    }
    // Minimal little-endian APP1, one SHORT in IFD0 and no IFD1.
    return {insert,0,{0xff,0xe1,0,34,'E','x','i','f',0,0,'I','I',42,0,8,0,0,0,
                      1,0,0x12,1,3,0,1,0,0,0,Byte(value),0,0,0,0,0,0,0}};
}
}
