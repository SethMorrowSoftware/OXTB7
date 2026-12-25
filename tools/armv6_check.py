#!/usr/bin/env python3
"""Check that ARM programs and libraries run on a Raspberry Pi 1 and Zero: that
they hold only code an ARMv6 processor runs, and start on Raspbian 9.

    python3 tools/armv6_check.py linux-armv6-bin
    python3 tools/armv6_check.py prebuilt/lib/linux/armv6/libcurl.a

The Raspberry Pi 1 and Zero have an ARM1176: ARMv6 with VFPv2, and neither
Thumb-2 nor NEON. It ends a program at the first instruction it does not have
("Illegal instruction"). One ARMv7 library or start-up file is enough to put
such instructions into a program, and a test meets them only when it runs that
very part of it.

Compilers and assemblers write into every ARM file what processor it is for
(the .ARM.attributes section, "Addenda to, and Errata in, the ABI for the Arm
Architecture"), and the linker gives a program the most of what its parts ask
for. This reads those of each ELF file named, of the files in a folder and of
a static library's members (.a), and lists what an ARM1176 does not have.

Many of those boards still have the system they were set up with, so a program
must also start on Raspbian 9 (Stretch, 2017). It does when it asks the C and
C++ libraries for no version of a function that came after theirs; what the
engines would need newer ones for, tools/armv6_glibc.c makes. A static library
asks for no versions: the linker chooses them.
"""

import os
import struct
import sys

EM_ARM = 40
SHT_ARM_ATTRIBUTES = 0x70000003
SHT_GNU_VERNEED = 0x6ffffffe

TAG_FILE = 1
TAG_CPU_NAMES = (4, 5)
TAG_CPU_ARCH = 6
TAG_THUMB_ISA = 9
TAG_FP_ARCH = 10
TAG_ADVANCED_SIMD = 12
TAG_COMPATIBILITY = 32
TAG_MP_EXTENSION = 42
TAG_DIVIDE = 44

# The architectures up to the ARM1176's own, ARMv6KZ (7), and ARMv6K (9),
# whose number comes after ARMv6T2's (8)
ARMV6 = set(range(8)) | {9}
ARCHITECTURES = {8: 'ARMv6T2', 10: 'ARMv7', 11: 'ARMv6-M', 12: 'ARMv6S-M', 13: 'ARMv7E-M'}
VFPV2 = 2
FLOATING_POINT = {3: 'VFPv3', 4: 'VFPv3-D16', 5: 'VFPv4', 6: 'VFPv4-D16'}

# The newest versions Raspbian 9's libraries have: glibc 2.24, and the
# libstdc++ and libgcc of GCC 6
RASPBIAN_9 = {'GLIBC': (2, 24), 'GLIBCXX': (3, 4, 22), 'CXXABI': (1, 3, 10), 'GCC': (6,)}


def _uleb128(data, at):
    value = shift = 0
    while True:
        byte = data[at]
        at += 1
        value |= (byte & 0x7f) << shift
        shift += 7
        if not byte & 0x80:
            return value, at


def _text(data, at):
    end = data.index(b'\0', at)
    return data[at:end].decode('ascii', 'replace'), end + 1


def _file_attributes(section):
    """{tag: value} of an .ARM.attributes section, those for the whole file."""
    found = {}
    if section[:1] != b'A':
        return found
    at = 1
    while at + 4 <= len(section):
        size, = struct.unpack_from('<I', section, at)
        end = at + size
        vendor, here = _text(section, at + 4)
        while vendor == 'aeabi' and here < end:
            scope = section[here]
            stop = here + struct.unpack_from('<I', section, here + 1)[0]
            here += 5
            while scope == TAG_FILE and here < stop:
                tag, here = _uleb128(section, here)
                if tag == TAG_COMPATIBILITY:
                    _, here = _uleb128(section, here)
                    found[tag], here = _text(section, here)
                elif tag in TAG_CPU_NAMES or tag > 32 and tag % 2:
                    found[tag], here = _text(section, here)
                else:
                    found[tag], here = _uleb128(section, here)
            here = stop
        at = end
    return found


def _sections(elf):
    """(type, offset, size, link, info) of each section of a 32-bit ELF file."""
    offset, = struct.unpack_from('<I', elf, 32)
    size, count = struct.unpack_from('<HH', elf, 46)
    for i in range(count):
        entry = struct.unpack_from('<IIIIIIII', elf, offset + i * size)
        yield entry[1], entry[4], entry[5], entry[6], entry[7]


def attributes(elf):
    """{tag: value} of an ARM ELF file's build attributes, or None when it
    has none."""
    for kind, start, length, _, _ in _sections(elf):
        if kind == SHT_ARM_ATTRIBUTES:
            return _file_attributes(elf[start:start + length])
    return None


def versions(elf):
    """The versions a program or shared library asks other libraries for
    (GLIBC_2.4, ...), sorted."""
    sections, found = list(_sections(elf)), set()
    for kind, at, _, link, count in sections:
        if kind != SHT_GNU_VERNEED:
            continue
        names = sections[link][1]
        for _ in range(count):
            _, entries, _, entry, following = struct.unpack_from('<HHIII', elf, at)
            entry += at
            for _ in range(entries):
                name, further = struct.unpack_from('<II', elf, entry + 8)
                found.add(_text(elf, names + name)[0])
                entry += further
            at += following
    return sorted(found)


def too_new(version):
    """Whether Raspbian 9 lacks this version of its library."""
    library, _, number = version.rpartition('_')
    newest = RASPBIAN_9.get(library)
    if newest is None:
        return False
    # (GLIBC_PRIVATE: what glibc's own parts use, another in each release)
    parts = number.split('.')
    return not all(p.isdigit() for p in parts) or tuple(int(p) for p in parts) > newest


def needs(elf):
    """What an ELF file asks for that an ARM1176, or Raspbian 9, does not
    have: a list of names, empty when it runs there."""
    # 32-bit, little-endian
    if elf[4:6] != b'\x01\x01' or struct.unpack_from('<H', elf, 18)[0] != EM_ARM:
        return ['a processor that is not 32-bit ARM']
    found = attributes(elf)
    if not found:
        return ['a processor it does not name']
    out = []
    arch = found.get(TAG_CPU_ARCH, 0)
    if arch not in ARMV6:
        out.append(ARCHITECTURES.get(arch, 'ARMv8 or later'))
    # (3 is Thumb as far as the architecture has it)
    if found.get(TAG_THUMB_ISA, 0) == 2:
        out.append('Thumb-2')
    fp = found.get(TAG_FP_ARCH, 0)
    if fp > VFPV2:
        out.append(FLOATING_POINT.get(fp, 'ARMv8 floating point'))
    if found.get(TAG_ADVANCED_SIMD, 0):
        out.append('NEON')
    if found.get(TAG_MP_EXTENSION, 0):
        out.append('the multiprocessing extension')
    if found.get(TAG_DIVIDE, 0) == 2:
        out.append('divide instructions')
    return out + [v for v in versions(elf) if too_new(v)]


def members(archive):
    """(name, bytes) of each file in a static library (GNU ar's format)."""
    at, names = 8, b''
    while at + 60 <= len(archive):
        name = archive[at:at + 16].decode('ascii', 'replace').rstrip()
        size = int(archive[at + 48:at + 58])
        data = archive[at + 60:at + 60 + size]
        if name == '//':
            names = data
        elif name not in ('/', '/SYM64/'):
            if name[1:].isdigit() and name[0] == '/':
                start = int(name[1:])
                name = names[start:names.index(b'\n', start)].decode('utf-8', 'replace')
            yield name.rstrip('/'), data
        # members begin at even places
        at += 60 + size + size % 2


def problems(path):
    """What keeps a file from running on a Raspberry Pi 1 or Zero: a list of
    sentences. A file that is neither ELF nor a static library has none."""
    with open(path, 'rb') as f:
        data = f.read()
    if data[:4] == b'\x7fELF':
        parts = [(path, data)]
    elif data[:8] == b'!<arch>\n':
        parts = [('%s(%s)' % (path, name), part) for name, part in members(data) if part[:4] == b'\x7fELF']
    else:
        return []
    return ['%s needs %s' % (name, ', '.join(asked)) for name, asked in
            ((name, needs(part)) for name, part in parts) if asked]


def check(paths):
    """Print what is wrong with the files at paths, folders with all they
    hold; whether nothing is."""
    files = []
    for path in paths:
        if os.path.isdir(path):
            files += sorted(os.path.join(d, n) for d, _, names in os.walk(path) for n in names)
        else:
            files.append(path)
    wrong = [p for path in files if os.path.isfile(path) for p in problems(path)]
    for problem in wrong:
        print('not for a Raspberry Pi 1 or Zero: ' + problem)
    return not wrong


def main(argv):
    paths = argv[1:]
    if not paths or paths[0].startswith('-'):
        print(__doc__)
        return 2
    missing = [p for p in paths if not os.path.exists(p)]
    if missing:
        raise SystemExit('not there: ' + ', '.join(missing))
    if not check(paths):
        return 1
    print('only ARMv6 code, for Raspbian 9 and later: ' + ', '.join(paths))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
