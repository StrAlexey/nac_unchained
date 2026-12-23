#!/usr/bin/env python3
"""Static proof for NAC UNCHAINED module 12, switch COVER_FRESH (read-only; touches nothing).

Run:  python3 -I libiap_cover_proof.py path/to/libiap.so
The file is /usr/lib/libiap.so copied off the NAC: stock 44.07.33.32 (110312 bytes) or
already patched by module 12 - the checks must pass on both.

It re-derives, from the bytes of the file only:
  1. the patched instruction (file 0x8694 = VA 0x34f48694) and its neighbours;
  2. that every access to the "artwork fetched OK" flag in the whole .text goes to ONE cell;
  3. who sets / resets / reads that cell;
  4. the two path formats and the empty suffix.
Nothing here executes libiap; it is reading ARM code, nothing more.
"""
import os, struct, sys

if len(sys.argv) != 2:
    sys.exit('usage: python3 -I libiap_cover_proof.py path/to/libiap.so')
path = sys.argv[1]
d = open(path, 'rb').read()
B = 0x34f40000                    # VA = file offset + B for everything we read (text, rodata)
TA, TS = 0x34f41348, 0x155b4      # .text
u32 = lambda va: struct.unpack_from('<I', d, va - B)[0]
ok = True
def check(name, cond):
    global ok
    ok = ok and cond
    print(("PASS " if cond else "FAIL ") + name)

check("file size 110312", len(d) == 110312)

# 1. the patched instruction
SITE = 0x34f48694
check("0x34f48694 is 'mov r9,#0' (stock e3a09000) or '#1' (ours e3a09001)",
      u32(SITE) in (0xe3a09000, 0xe3a09001))
print("     word at the site:", "%08x" % u32(SITE), "(stock)" if u32(SITE) == 0xe3a09000 else "(patched)")
check("next word is 'b 0x34f48a08' (ea0000da)", u32(SITE + 4) == 0xea0000da)

# who branches to the site (any condition)
tg = []
for a in range(TA, TA + TS, 4):
    x = u32(a)
    if ((x >> 24) & 0xf) in (0xa, 0xb):
        imm = x & 0xffffff
        if imm & 0x800000: imm -= 1 << 24
        if a + 8 + imm * 4 == SITE: tg.append(hex(a))
check("exactly one branch instruction targets the site: %s" % tg, tg == ['0x34f4868c'])
check("no word in the file holds the site address", struct.pack('<I', SITE) not in d)

# 2/3. the flag cell
def lit_add(lit, add):           # ldr rX,[pc,#..] at lit ; add rY,pc,rX at add
    return (add + 8 + u32(lit)) & 0xffffffff
sites = {
    "set 1  (state 'Album art retrieved with success') 0x34f489f0": (0x34f48c54, 0x34f489ec),
    "re-read after path pick                            0x34f48a6c": (0x34f48c60, 0x34f48a68),
    "reset 0 (entry of the non-cached branch)           0x34f4871c": (0x34f48c18, 0x34f48704),
    "old flag read for r9                               0x34f486e8": (0x34f48c14, 0x34f486c8),
}
cells = {k: lit_add(*v) - 0xdc0 for k, v in sites.items()}
for k, v in cells.items(): print("     %-64s cell 0x%08x" % (k, v))
check("all four accesses resolve to ONE cell", len(set(cells.values())) == 1)
FLAG = next(iter(cells.values()))

# every [Rn,#-0xdc0] in the file, and every sub/add with #3520
acc = []
for a in range(TA, TA + TS, 4):
    x = u32(a)
    if ((x >> 25) & 7) == 2 and not ((x >> 23) & 1) and ((x >> 24) & 1) and (x & 0xfff) == 0xdc0:
        acc.append(a)
check("only 4 loads/stores use [Rn,#-0xdc0] in the whole .text: %s" % [hex(a) for a in acc],
      acc == [0x34f486e8, 0x34f4871c, 0x34f489f0, 0x34f48a6c])
def immdp(x):
    v = x & 0xff; r = ((x >> 8) & 15) * 2
    return ((v >> r) | (v << (32 - r))) & 0xffffffff if r else v
bad = [hex(a) for a in range(TA, TA + TS, 4)
       if ((u32(a) >> 25) & 7) == 1 and immdp(u32(a)) == 3520 and ((u32(a) >> 21) & 15) in (2, 4)]
check("no sub/add Rd,Rn,#3520 (no other way to form the cell address): %s" % bad, not bad)
check("no absolute pointer to the cell in the file", struct.pack('<I', FLAG) not in d)

# 4. formats
def cstr(va):
    o = va - B
    return d[o:d.index(b'\0', o)].decode('latin1')
f_d = cstr(lit_add(0x34f48c68, 0x34f48a94)); f_llu = cstr(lit_add(0x34f48c74, 0x34f48ac4))
s_d = cstr(lit_add(0x34f48c64, 0x34f48a84)); s_llu = cstr(lit_add(0x34f48c70, 0x34f48ab8))
check("transfer-id format is " + repr(f_d), f_d == '%s/%d_artwork%s')
check("track format is " + repr(f_llu), f_llu == '%s/%llu_artwork%s')
check("both suffixes are the empty string", s_d == '' and s_llu == '')
check("state-1 message is 'Album art retrieved with success'",
      cstr(lit_add(0x34f48c50, 0x34f489b8)).startswith('[iap] Album art retrieved with success'))
check("cached message is 'using cached artwork'",
      cstr(lit_add(0x34f48c08, 0x34f48654)).startswith('[iap] using cached artwork'))

print()
print("RESULT:", "ALL PASS" if ok else "FAILURES ABOVE")
sys.exit(0 if ok else 1)
