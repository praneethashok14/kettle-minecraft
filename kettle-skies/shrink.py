"""Lossless PNG squeeze. Usage: python3 shrink.py <in.zip> <out.zip>  (needs pyoxipng)"""
import sys, zipfile, oxipng
from concurrent.futures import ThreadPoolExecutor
i = zipfile.ZipFile(sys.argv[1]); data = {n: i.read(n) for n in i.namelist()}
squeeze = lambda n: oxipng.optimize_from_memory(data[n], level=1) if n.endswith('.png') else data[n]
with ThreadPoolExecutor(4) as p: out = dict(zip(data, p.map(squeeze, data)))
with zipfile.ZipFile(sys.argv[2], 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as o:
    for n in sorted(out): o.writestr(n, out[n])
