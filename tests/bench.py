"""Run from the project root after build.cmd. Requires Pillow and valid RAWs with JPEGs."""
import hashlib, statistics, subprocess, sys, tempfile
from pathlib import Path
from shutil import copyfile
from PIL import Image

def invoke(paths):
    result = subprocess.check_output(['build/invoke.exe', *paths],timeout=25)
    return list(map(float,result.split()))

def check(path):
    out=path.with_name(path.stem+'_extracted.jpg')
    jpeg=out.read_bytes()
    with Image.open(out) as im:
        # A new or updated EXIF header may precede the unchanged compressed scan.
        scan=jpeg[im.fp.tell():]
        assert len(scan)>2 and scan in path.read_bytes()
        im.load()
        dims=im.size
    out.unlink()
    return dims

def bench(paths,n):
    hashes=[hashlib.sha256(p.read_bytes()).digest() for p in paths]
    runs=[]
    for _ in range(n):
        runs.append(invoke(paths))
        for p in paths:
            dims=check(p)
    assert hashes==[hashlib.sha256(p.read_bytes()).digest() for p in paths]
    print(paths[0].name if len(paths)==1 else f'batch {len(paths)}',
          sum(p.stat().st_size for p in paths),dims if len(paths)==1 else '',
          'invoke/total/max ms',*(round(v,2) for v in
          (statistics.mean(r[0] for r in runs),statistics.mean(r[1] for r in runs),max(r[1] for r in runs))))

with tempfile.TemporaryDirectory(prefix='RAW test ') as folder:
    root=Path(folder)
    paths=[]
    for src in sorted(Path(sys.argv[1]).glob('*')):
        if src.suffix.lower() in '.arw .cr2 .cr3 .nef .dng .orf .raf .rw2 .pef'.split():
            paths.append(copyfile(src,root/src.name))
    assert paths
    bad=root/'broken.nef'
    bad.write_bytes(b'broken'*1024)
    other=root/'other.txt'
    other.touch()
    assert not invoke([other]) and not invoke([paths[0],other])
    assert subprocess.run(['dist/RawWorker.exe',bad,paths[0]]).returncode==1
    assert not (root/'broken_extracted.jpg').exists()
    check(paths[0])
    for p in paths:
        bench([p],5)
    bench(paths,5)
    subprocess.check_call(['dist/RawWorker.exe',paths[0],paths[0]])
    assert paths[0].with_name(paths[0].stem+'_extracted_1.jpg').read_bytes()==paths[0].with_name(paths[0].stem+'_extracted.jpg').read_bytes()
