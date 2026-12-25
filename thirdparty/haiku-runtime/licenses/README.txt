The libraries in this lib folder

On Haiku, OXTB7 draws through X11 and GTK 2, which Haiku does not have, so
OXTB7 brings them here for itself and its standalones. A standalone for Haiku
carries this lib folder, so leave this licenses folder in it.

libX11.so and libXext.so
  Xlibe 0.3.3, as HaikuPorts built it: X11's calls on Haiku's own windows
  Copyright and license: Xlibe.txt
  Source: https://github.com/waddlesplash/xlibe/tree/0.3.3

libgtk-x11-2.0.so and libgdk-x11-2.0.so
  GTK 2.24.33 and its GDK, as OXT Lite 7 built them
  Copyright and license: GTK.txt, LGPL-2.1.txt
  Source: https://download.gnome.org/sources/gtk+/2.24/gtk+-2.24.33.tar.xz

libatk-1.0.so
  ATK 2.38.0, as OXT Lite 7 built it
  Copyright and license: ATK.txt, LGPL-2.1.txt
  Source: https://download.gnome.org/sources/atk/2.38/atk-2.38.0.tar.xz

The other libraries are part of OXTB7, under the GNU General Public License,
version 3. Their source is in engine/src (haiku_*.cpp) and
thirdparty/haiku-runtime/src, at the tag of each release in
https://github.com/SethMorrowSoftware/OXTB7.
