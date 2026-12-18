"""Use the local Nikon sample and temporary copies with controlled TIFF tags."""
from io import BytesIO
from pathlib import Path
from struct import pack, unpack_from, pack_into
from tempfile import TemporaryDirectory
import subprocess
from PIL import Image, ImageOps

def extract(path):
    subprocess.run(['dist/RawWorker.exe',path],check=True)
    return path.with_name(path.stem+'_extracted.jpg').read_bytes()

def set_orientation(raw, value):
    endian={'II':'<','MM':'>'}[raw[:2].decode()]
    directory=unpack_from(endian+'I',raw,4)[0]
    count=unpack_from(endian+'H',raw,directory)[0]
    for i in range(count):
        offset=directory+2+12*i
        if unpack_from(endian+'HHI',raw,offset)==(274,3,1):
            pack_into(endian+'H',raw,offset+8,value)
            return
    raise AssertionError('No Orientation in IFD0')

def app1(endian, tag):
    # Include Make at an absolute TIFF offset to detect broken data pointers.
    n=1+int(tag is not None)
    tiff=(b'II' if endian=='<' else b'MM')+pack(endian+'HIH',42,8,n)
    tiff+=pack(endian+'HHII',271,2,6,14+12*n)
    if tag is not None:
        tiff+=pack(endian+'HHIHH',274,3,1,tag,0)
    payload=b'Exif\0\0'+tiff+b'\0'*4+b'Nikon\0'
    return b'\xff\xe1'+pack('>H',len(payload)+2)+payload

with TemporaryDirectory() as tmp:
    root=Path(tmp)
    samples=Path('build/samples')
    for name in ('iss030e122639.NEF','RAW_CANON_5DMARK2_PREPROD.CR2'):
        raw=bytearray((samples/name).read_bytes())
        original=None
        for value in range(1,9):
            set_orientation(raw,value)
            path=root/(str(value)+name)
            path.write_bytes(raw)
            jpeg=extract(path)
            if value==1:
                original=jpeg
                assert original in raw
            else:
                assert jpeg[:2]+jpeg[38:]==original
            with Image.open(BytesIO(jpeg)) as image:
                assert image.getexif().get(274,1)==value,(name,value,image.getexif())
                assert ImageOps.exif_transpose(image).size==(image.size[::-1] if value>=5 else image.size)
        print(name,'orientations 1..8 OK')
    sony=root/'sony.ARW'
    sony.write_bytes((samples/'SLT-A99V.ARW').read_bytes())
    assert Image.open(BytesIO(extract(sony))).getexif()[274]==3
    print('Sony A99V original orientation 3 OK')

    start=raw.index(original)
    # A shorter valid JPEG frees space for an existing APP1 within this RAW.
    smaller=root/'smaller.ARW'
    smaller.write_bytes((samples/'SLT-A77V.ARW').read_bytes())
    short=extract(smaller)
    assert len(short)+100<len(original)
    set_orientation(raw,6)
    for endian in ('<','>'):
        for old in (None,1,8):
            header=app1(endian,old)
            preview=short[:2]+header+short[2:]
            raw[start:start+len(preview)]=preview
            path=root/f'case-{ord(endian)}-{old}.CR2'
            path.write_bytes(raw)
            jpeg=extract(path)
            with Image.open(BytesIO(jpeg)) as im:
                assert im.getexif()[271]=='Nikon'
                assert im.getexif()[274]==(8 if old==8 else 6)
                assert jpeg.endswith(short[2:])
                assert jpeg.count(b'Exif\0\0')==1
                if old==8: assert jpeg==preview
    print('Existing EXIF, both byte orders, missing/neutral/specific tags OK')
