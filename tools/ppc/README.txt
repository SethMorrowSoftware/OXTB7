OXT Lite 7.4.1 PowerPC/Tiger build - preserved working state (from /tmp before shutdown)
========================================================================================

src/oxtl7-ppc-src     MASTER SOURCE TREE - OXT 7.4.1 with all Tiger/PPC ports.
                      This is the authoritative copy; the guest ~/oxtl7-ppc is
                      synced from here (engine/src was verified identical).
src/openssl-ppc       OpenSSL 1.1.1w tree configured on host (darwin-ppc-cc);
                      guest builds it with make (Tiger perl is too old for Configure).
src/lc652             LiveCode 6.5.2 donor reference tree (extracted).

tools/genmake.py      Generates Makefile.ppc from gyp file lists.
tools/minigyp.py      Mini gyp parser used by genmake.
tools/push-ppc-src.sh Incremental push of source to guest.
tools/Makefile.ppc    The generated PPC makefile (also on guest at ~/oxtl7-ppc/).
tools/ssh-tiger.sh    ssh helper: /path/to/ssh-tiger.sh 'cmd args...'
tools/scp-tiger.sh    scp helper (puts to guest / use user@localhost:path).
tools/SkAtomics_darwin.h  Shim for Skia on gcc-4.0/ppc.
tools/build-externals.sh  Externals build script used on guest.
tools/build-prebuilt-ppc.sh

staging/oxt7-app-staging  App bundle staging (Tools/Toolset/Externals/Runtime).
                          Bundle is oxtl7.app (exec/MacOS/oxtl7, CFBundleName=oxtl7,
                          icons oxtl7.icns/oxtl7Doc.icns). Deploy binary:
                          cp out/bin/oxtl7 -> bundle Contents/MacOS/oxtl7
staging/oxtl7-prebuilt    misc prebuilt staging.
staging/vmshare           shared-folder content for the VM.
archives/oxt7-app.tar.gz  Packaged app bundle (push to guest, untar ~/).
                          NOTE: was LiveCode-Community.app; now oxtl7.app.
archives/openssl-configured.tgz  Host-configured OpenSSL tree archive.
archives/src-snapshot.tar.gz     engine/src snapshot (all current sources).
archives/guest-tmp-tests.tgz     guest /tmp test programs (apitest*, mtest, etc).
archives/livecode-6.5.2.tar.gz, icu4c-58_2-src.tgz, openssl-1.1.1w.tar.gz - upstream src.
logs/                 genmake logs, cmd/fac/tok diff dumps, screenshots.

Guest (persists on 10.4-boot.img - safe across shutdown):
  ~/oxtl7-ppc          synced source + Makefile.ppc + build objects
  ~/oxtl7-ppc/out/bin/oxtl7   latest engine binary (built 21:2x)
  ~/oxtl7.app                 packaged app (renamed from LiveCode-Community.app;
                              exec=oxtl7, CFBundleName=oxtl7, oxtl7*.icns)
  ~/tiger-build               6.5.2 donor build incl. ppc externals
  ssh:  ssh -i ~/.ssh/tiger_key -p 2222 + legacy algos (see tools/ssh-tiger.sh)

CURRENT DEBUG STATE (updated Fri ~00:10):
  IDE FULLY BOOTS on Tiger: menubar "OXT Lite", toolbar, tools palette, stacks
  render correctly. Process stable at 0% CPU idle.
  VERIFIED WORKING:
    - Stack save/load: writes authentic REVO7000 (LC7) format stacks
    - Script engine: AppleEvent 'do script' evaluates ("answer 2+2" -> dialog "4")
    - Menus, window dragging, tooltips, modal dialogs
  FIXED THIS SESSION:
    - MCS_getsystemlocale use-after-free (retain identifier across CFRelease)
    - CGBitmapContextCreate(NULL) -> GetData()==NULL on Tiger: explicit pixel
      buffers in osxmisc.cpp + mac-pasteboard.mm
    - NSDisableScreenUpdates extern decls in osxmisc.cpp
    - CLICKS: [NSApp orderedWindows] is NOT reliable z-order on Tiger ->
      rewrote MCPlatformGetWindowAtPoint to use Carbon GetWindowList
      (front-to-back) + GetWindowBounds(kWindowStructureRgn) + map
      WindowRef->NSWindow via -windowRef. Verified: winnum 633/670 matches
      event window; MouseDown/MouseUp dispatch to correct platformWindow.
  KNOWN ISSUES (next session):
    - Stack button ACTIONS don't fire: dispatch reaches
      MCPlatformHandleMouseDown (desktop.cpp:348); suspect
      MCmousestackptr != findstackd(p_window) or mdown() fails silently.
      Next: NSLog MCmousestackptr/t_stack at desktop.cpp:364.
    - Double "OXT Lite" app menu in menubar (cosmetic).
    - inputContext (NSTextInputContext) is 10.6+; called in IME paths
      (insertText/setMarkedText/unmarkText/DoResetTextInput) - latent.
  DEBUG LOGS STILL IN CODE (strip before final):
    mac-core.mm: WinAtPoint result NSLog, dispatch MouseDown/MouseUp NSLog
    mac-window.mm: mouseDown NSLog, handleMousePress NSLog
  /tmp/click on guest: CGPostMouseEvent injector (click x y) - works from SSH.

UPDATE (Fri 21:3x): Renamed app to oxtl7.app everywhere; menubar now shows
  "oxtl7". FIXED this session:
    - Duplicate/empty app menu: Tiger needs -[NSApp setAppleMenu:] BEFORE
      setMainMenu: while app menu is submenu of index 0 (mac-menu.mm).
    - Missing Localisation.strings -> raw appMenu.* titles (copied to .lproj).
    - REVO7000 stack pickle: doubles stored little-endian on wire ->
      IO_read/write_real8 now swap under __BIG_ENDIAN__ (mcio.cpp). Fixed
      scalefactor=0 invisible windows + zeroed DataGrid column widths.
    - kern.osproductversion missing on Tiger -> MCmajorosversion/systemVersion
      were 0.0.0 -> revEnvironmentPlatform()="MacOS Classic" -> NO externals
      ever loaded (extension filter). Now Gestalt gestaltSystemVersionMajor/
      Minor/BugFix (dskmac.cpp). Externals load; Dictionary fully works.
    - Icon: custom makeicns (guest /tmp/makeicns.m) writes classic
      is32/il32/ih32/it32 + masks, icns PackBits variant; installed as
      oxtl7.icns + oxtl7Doc.icns. Copied to host oxt7-ppc-work/oxtl7.icns.
    - Version strings: standalone template plist 6.5.2.3014 -> 7.4.1.7410.

host-tmp/   Complete sweep of host /tmp (sockets & system files excluded).
guest-tmp/  Complete sweep of guest /tmp (tarball + extracted contents).
            archives/guest-tmp-backup2.tgz = second sweep incl. click tool.

NOTE: Work continues from ~/Desktop/oxt7-ppc-work/src/oxtl7-ppc-src -
/tmp is volatile and is no longer used for source.
