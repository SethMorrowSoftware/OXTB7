#!/usr/bin/env python3
"""Generate a GNU-make-3.80-compatible Makefile for building the OXT 7.4.1
engine + libs as ppc on Tiger 10.4 (gcc-4.0), from minigyp JSON output."""
import json, os, sys, re

ROOT = '/home/user/CascadeProjects/Livecode-Community-7.4.1'
t = json.load(open('/tmp/ppc-targets.json'))

# Merge prebuilt targets (renamed to avoid collisions)
import subprocess
pre = json.loads(subprocess.check_output(
    ['python3', '/tmp/minigyp.py', ROOT,
     'prebuilt/libicu.gyp', 'prebuilt/libopenssl.gyp', 'prebuilt/libcurl.gyp']))
ren = {'libopenssl': 'prebuilt-libopenssl', 'libcurl': 'prebuilt-libcurl',
       'libicu': 'prebuilt-libicu'}
for k, v in pre.items():
    t[ren.get(k, k)] = v

def depkey(dep):
    if ':' in dep:
        dep = dep.split(':', 1)[1]
    dep = dep.split('#')[0]
    if dep in t: return dep
    # try renaming prebuilt->non or reverse
    if ('prebuilt-' + dep) in t: return 'prebuilt-' + dep
    return dep

BUILD_ORDER = ['libz', 'libpng', 'libjpeg', 'libgif', 'libpcre', 'libskia',
               'libCore', 'libFoundation', 'libGraphics',
               'libExternal', 'libExternalV1', 'security-community',
               'kernel', 'kernel-development']
FINAL = 'development'

# gcc-4.0 workarounds: (target, source) -> extra cflags
PERFILE = {
    ('libskia', 'thirdparty/libskia/src/core/SkDraw.cpp'): '-O0',   # ICE in get_indirect_ref_operands
}

# ppc/10.4 adjustments: drop x86 SSE2 opts from skia (keep *_none.cpp);
# libGraphics uses the in-tree ATSUI text backend (osxtext.cpp) instead of
# CoreText (10.5+ only) -- same MCG* interface, Tiger-native implementation.
def ppc_filter(name, srcs):
    out = []
    for s in srcs:
        if name == 'libskia' and re.search(r'opts/', s) and '_none' not in s:
            continue
        # Skia's GPU (Ganesh) backend is hard-wired little-endian -- GrTypes.h
        # #errors out on big-endian. The Mac raster path never instantiates a
        # GPU device, so these two TUs are dead weight upstream anyway.
        if name == 'libskia' and s in ('src/image/SkImage_Gpu.cpp',
                                       'src/image/SkSurface_Gpu.cpp'):
            continue
        if name == 'libGraphics' and s == 'src/coretext.cpp':
            s = 'src/osxtext.cpp'
        if name == 'kernel':
            if 'haiku-menus' in s:
                continue
            # Tiger uses the ATSU text layout and QuickTime player paths;
            # the gyp's '!= macosx10.6' branch dropped them, but that branch
            # really means "10.7+" upstream.
            if s in ('src/coretextlayout.mm', 'src/mac-av-player.mm'):
                continue
        out.append(s)
    if name == 'kernel':
        for extra in ('src/mac-qt-player.mm', 'src/mac-qt-recorder.mm',
                      'src/osxtextlayout.cpp'):
            if extra not in out:
                out.append(extra)
    return out

def gather_deps(name, seen):
    """Return ordered unique list of transitive dep target names."""
    order = []
    def walk(n):
        if n in seen: return
        seen.add(n)
        for d in t.get(n, {}).get('dependencies', []):
            walk(depkey(d))
        order.append(n)
    walk(name)
    return order

def dep_settings_for(name):
    """include_dirs/defines/libraries propagated to `name` from its deps."""
    incs, defs, libs = [], [], []
    direct = set(depkey(d) for d in t[name].get('dependencies', []))
    seen = set()
    for d in gather_deps(name, seen):
        dk = depkey(d)
        if dk == name or dk not in t: continue
        ds = t[dk].get('dep_settings', {})
        dd = t[dk]['dir']
        for key in ('all_dependent_settings', 'export_dependent_settings'):
            st = ds.get(key) or {}
            incs += [os.path.normpath(os.path.join(dd, i)) for i in st.get('include_dirs', [])]
            defs += st.get('defines', [])
            libs += st.get('libraries', [])
        if dk in direct:
            st = ds.get('direct_dependent_settings') or {}
            incs += [os.path.normpath(os.path.join(dd, i)) for i in st.get('include_dirs', [])]
            defs += st.get('defines', [])
            libs += st.get('libraries', [])
    return incs, defs, libs

def rel_sources(name):
    dd = t[name]['dir']
    out = []
    for s in ppc_filter(name, t[name]['sources']):
        p = os.path.normpath(os.path.join(dd, s)) if not s.startswith('out/') else s
        out.append(p)
    return out

o = []
W = o.append
W('# Auto-generated ppc/Tiger Makefile for OXT-Lite 7.4.1')
W('SDK := /Developer/SDKs/MacOSX10.4u.sdk')
W('CC := /Developer/usr/bin/gcc-4.0')
W('CXX := /Developer/usr/bin/g++-4.0')
W('AR := /Developer/usr/bin/ar')
W('RANLIB := /Developer/usr/bin/ranlib')
W('COMMON := -arch ppc -isysroot $(SDK) -mmacosx-version-min=10.4 -O2 -fmessage-length=0 -fvisibility=hidden')
W('CFLAGS := $(COMMON) -std=gnu99')
W('CXXFLAGS := $(COMMON) -fno-exceptions -fno-rtti')
# [[ Tiger ]] The 10.4u SDK predates the named MAC_OS_X_VERSION_* constants,
#   so guard tests like `MAX_ALLOWED < MAC_OS_X_VERSION_10_6` silently invert
#   (undefined -> 0). Define the full set globally in addition to globdefs.h
#   so translation units that never include it still evaluate correctly.
W('BASEDEFS := -DTARGET_PLATFORM_MACOS_X -D_MACOSX -D_RELEASE -DNDEBUG -D__STDC_LIMIT_MACROS -D__STDC_CONSTANT_MACROS \
	-DMAC_OS_X_VERSION_10_5=1050 -DMAC_OS_X_VERSION_10_6=1060 -DMAC_OS_X_VERSION_10_7=1070 \
	-DMAC_OS_X_VERSION_10_8=1080 -DMAC_OS_X_VERSION_10_9=1090 -DMAC_OS_X_VERSION_10_10=101000 \
	-DMAC_OS_X_VERSION_10_11=101100 -DMAC_OS_X_VERSION_10_12=101200')
W('BASEINCS := -Iprebuilt/include')
W('GEN := out/gen')
W('OBJ := out/obj')
W('LIBDIR := out/lib')
W('')
W('all: $(LIBDIR) oxtl7')
W('')

# ---- generated sources ----
W('$(GEN)/include/revbuild.h: version engine/include/revbuild.h.in util/encode_version.pl')
W('\t@mkdir -p $(GEN)/include')
W('\tperl util/encode_version.pl engine $(GEN)')
W('')
W('out/bin/perfect: util/perfect/perfect.c')
W('\t@mkdir -p out/bin')
W('\t$(CC) -arch ppc -O2 -o $@ $<')
W('')
W('$(GEN)/src/encodederrors.cpp: engine/src/executionerrors.h engine/src/parseerrors.h util/encode_errors.pl')
W('\t@mkdir -p $(GEN)/src')
W('\tperl util/encode_errors.pl engine/src $@')
W('')
W('$(GEN)/src/hashedstrings.cpp: engine/src/lextable.cpp util/hash_strings.pl out/bin/perfect')
W('\t@mkdir -p $(GEN)/src')
W('\tperl util/hash_strings.pl engine/src/lextable.cpp $@ out/bin/perfect')
W('')
W('$(GEN)/src/quicktimestubs.mac.cpp: engine/src/quicktime.stubs util/weak_stub_maker.pl')
W('\t@mkdir -p $(GEN)/src')
W('\tperl util/weak_stub_maker.pl engine/src/quicktime.stubs $@')
W('')
W('$(GEN)/src/startupstack.cpp: engine/src/Environment.rev util/compress_data.pl')
W('\t@mkdir -p $(GEN)/src')
W('\tperl util/compress_data.pl engine/src/Environment.rev $@ MCstartupstack')
W('')
W('$(GEN)/src/appicon.cpp: engine/rsrc/appicon-32.png util/encode_binary.pl')
W('\t@mkdir -p $(GEN)/src')
W('\tperl util/encode_binary.pl engine/rsrc/appicon-32.png $@ MCappicon')
W('')

COMPILABLE = ('.c', '.cpp', '.cc', '.mm', '.m', '.S')
libfiles = {}
for name in BUILD_ORDER:
    srcs = [s for s in rel_sources(name) if s.endswith(COMPILABLE)]
    incs, defs, _ = dep_settings_for(name)
    own_incs = [os.path.normpath(os.path.join(t[name]['dir'], i)) for i in t[name]['include_dirs']]
    all_incs = own_incs + incs + ['$(GEN)/include', '$(GEN)/src']
    all_defs = [d for d in t[name]['defines'] if d] + defs
    if name == 'libskia':
        all_defs.append('SK_ATOMICS_PLATFORM_H=\\"../../src/ports/SkAtomics_darwin.h\\"')
        all_defs.append('SK_NO_CORETEXT')
    libfiles[name] = srcs
    # Engine objects may #include generated headers/sources (revbuild.h,
    # hashedstrings.cpp), so order them after codegen.
    gdep = ' $(GEN)/include/revbuild.h $(GEN)/src/hashedstrings.cpp' \
        if name in ('kernel', 'kernel-development') else ''
    for s in srcs:
        obj = '$(OBJ)/%s/%s.o' % (name, s.replace('/', '__'))
        W('%s: %s%s' % (obj, s, gdep))
        comp = '$(CXX)' if s.endswith(('.cpp', '.cc', '.mm')) else '$(CC)'
        flags = '$(CXXFLAGS)' if 'CXX' in comp and comp == '$(CXX)' else '$(CFLAGS)'
        if s.endswith('.m'): comp, flags = '$(CC)', '$(CFLAGS) -ObjC'
        if s.endswith('.mm'): comp, flags = '$(CXX)', '$(CXXFLAGS)'
        W('\t@mkdir -p $(dir $@)')
        extra = PERFILE.get((name, s), '')
        W('\t%s %s %s $(BASEDEFS) %s %s -c -o $@ $<' % (
            comp, flags, extra,
            ' '.join('-D' + d for d in all_defs),
            ' '.join('-I' + i for i in all_incs)))
        W('')
    libbase = name[3:] if name.startswith('lib') else name
    lib = '$(LIBDIR)/lib%s.a' % libbase.replace('-', '_')
    objs = ' '.join('$(OBJ)/%s/%s.o' % (name, s.replace('/', '__')) for s in srcs)
    W('%s: %s' % (lib, objs))
    W('\t@mkdir -p $(LIBDIR)')
    W('\trm -f $@ && $(AR) cru $@ %s && $(RANLIB) $@' % objs)
    W('')
    libfiles[name] = lib

# ---- final executable ----
W('$(LIBDIR):')
W('\t@mkdir -p $(LIBDIR)')
incs, defs, dlibs = dep_settings_for(FINAL)
fsrcs = [s for s in rel_sources(FINAL) if s.endswith(COMPILABLE)]
for s in fsrcs:
    obj = '$(OBJ)/%s/%s.o' % (FINAL, s.replace('/', '__'))
    W('%s: %s $(GEN)/include/revbuild.h' % (obj, s))
    W('\t@mkdir -p $(dir $@)')
    W('\t$(CXX) $(CXXFLAGS) $(BASEDEFS) -Iengine/include -Iengine/src %s %s -c -o $@ $<' % (
        ' '.join('-I' + i for i in incs), ' '.join('-D' + d for d in defs)))
    W('')

linklibs = []
for d in gather_deps(FINAL, set()):
    dk = depkey(d)
    if dk in libfiles and t[dk].get('type') == 'static_library':
        linklibs.append(libfiles[dk])
    # gather libraries listed by dep targets (incl. framework paths)
    for l in t.get(dk, {}).get('libraries', []):
        linklibs.append(l)
for l in dlibs:
    linklibs.append(l)

# translation of library entries
def xl(lib):
    m = re.match(r'\$\(SDKROOT\)/System/Library/Frameworks/(\w+)\.framework', lib)
    if m: return '-framework ' + m.group(1)
    m = re.match(r'\$\(SDKROOT\)/usr/lib/lib(\w+)\.dylib', lib)
    if m: return '-l' + m.group(1)
    if lib.startswith('lib/'): return 'prebuilt/' + lib
    return lib

linkflags = [xl(l) for l in linklibs]
# Tiger: drop frameworks that don't exist on 10.4. CoreGraphics ships inside
# ApplicationServices on 10.4 (no standalone framework until 10.5).
linkflags = [f for f in linkflags if not any(x in f for x in ('CoreMedia', 'AVFoundation', 'CoreText', 'CoreGraphics'))]
# single-pass ld resolves left-to-right: prebuilt archives (ICU, OpenSSL)
# must come AFTER the objects/libs that reference them.
prebuilt_libs = [f for f in linkflags if f.startswith('prebuilt/')]
linkflags = [f for f in linkflags if not f.startswith('prebuilt/')]
# libiconv for foundation; pthread/dl come from libSystem
linkflags.append('-liconv')
# Tiger: classic HAL audio API (AudioHardware*/AudioDevice*) lives in CoreAudio.framework
linkflags.append('-framework CoreAudio')
# single-pass ld: repeat the circular group, then the prebuilt libs
circ = ['$(LIBDIR)/libkernel.a', '$(LIBDIR)/libkernel_development.a',
        '$(LIBDIR)/libFoundation.a', '$(LIBDIR)/libkernel.a']
linkflags += circ + prebuilt_libs

objs = ' '.join('$(OBJ)/%s/%s.o' % (FINAL, s.replace('/', '__')) for s in fsrcs)
gendeps = ' '.join(['$(GEN)/include/revbuild.h', '$(GEN)/src/encodederrors.cpp',
                    '$(GEN)/src/hashedstrings.cpp', '$(GEN)/src/quicktimestubs.mac.cpp'])
W('oxtl7: %s %s %s' % (gendeps, objs, ' '.join(libfiles[k] for k in BUILD_ORDER)))
W('\t@mkdir -p out/bin')
W('\t$(CXX) -arch ppc -isysroot $(SDK) -mmacosx-version-min=10.4 -o out/bin/oxtl7 %s %s' % (
    objs, ' '.join(linkflags)))
W('')
print('\n'.join(o))
