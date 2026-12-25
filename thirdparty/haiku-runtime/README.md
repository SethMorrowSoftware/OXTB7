# Haiku runtime libraries (x86_64)

On Haiku the engine draws through X11 and GTK 2, as on Linux. Haiku has
neither: Xlibe gives it X11 calls, and HaikuPorts has GTK 3 and 4 only. OXT
Lite 7 shipped these libraries in its `Runtime/Haiku/x86_64/lib` folder,
built for Haiku x86_64.

`x86_64/` holds the ones OXTB7 ships as they were there, unchanged:

| File | What it is | Licence |
| --- | --- | --- |
| `libX11.so`, `libXext.so` | Xlibe 0.3.3 (the X11 calls on Haiku's own windows), HaikuPorts' build | MIT, and X.Org's licences |
| `libatk-1.0.so` | ATK 2.38.0 | LGPL 2 or later |
| `libgdk-x11-2.0.so`, `libgtk-x11-2.0.so` | GTK 2.24.33 and its GDK | LGPL 2 or later |

They need, from HaikuPorts, `pango cairo glib2 gdk_pixbuf fontconfig
freetype harfbuzz`.

`src/` holds the source of the small ones, which `tools/build-haiku.sh`
builds. They are part of OXTB7, under its licence:

| File | Library | What it is |
| --- | --- | --- |
| `x11_supplement.c` | `libX11_supplement.so` | the X11 calls GDK makes that Xlibe does not have (OXT Lite 7's) |
| `xrender_supplement.c` | `libXrender_supplement.so` | the XRender calls the stand-in answers with nothing (OXT Lite 7's) |
| `cairo_xlib_stubs.c` | `libcairo_xlib_stubs.so` | the X11 surfaces Haiku's cairo does not have (OXT Lite 7's) |
| `xrender_stub.c` | `libXrender.so` | a stand-in that says there is no XRender |
| `xft_stub.c` | `libXft.so` | a stand-in that has no font |
| `xinerama_stub.c` | `libXinerama.so` | a stand-in that says Xinerama is not in use |

OXT Lite 7 had the three stand-ins ready built, without their source; these do
the same. Its fourth, `libcairo_xlib_stub.so`, is gone: nothing loaded it.

`licenses/` holds the notices of the libraries in `x86_64/`, and a
`README.txt` that says where the source of each is. They go with the
libraries, because the licences ask for that.

`tools/build-haiku.sh` puts all of these in `haiku-x86_64-bin/lib/`, with
their `.so.N` names, and the notices with the LGPL's text in
`haiku-x86_64-bin/lib/licenses/`. `tools/package.py` puts that folder beside
the IDE and the Haiku standalone engine, and Save as Standalone copies it.
