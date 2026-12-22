# Damaged pictures

Input for `tests/smoke/damaged-images.lc`, which the server engine runs in
CI (`tools/ci/check_build_output.py --server-test`). They are OXT-Beyond's
(its `tests/lcs-input-files/damaged-images`, made by its `make-damaged.py`),
the damage its file import fuzzer found in the picture readers, made on
purpose; the `whole.*` pictures are undamaged ones, which must load as
before. The fixes are OXT-Beyond's too, ported to OXTB7's engine
(`engine/src/ijpg.cpp`, `igif.cpp`, `ibmp.cpp`, `irle.cpp`, `mcio.cpp`).

What OXT Lite 7's engine (OXTB7 before the fixes, Linux x86_64 server
engine) did with each, and what it does now:

| File | What it is | Before | Now |
| --- | --- | --- | --- |
| `whole.png`, `.jpg`, `.gif`, `.bmp` | whole pictures | loaded | loaded, the same pixels |
| `ends-in-a-table.jpg` | a JPEG cut in its first quantisation table | crashed | refused |
| `ends-in-its-profile.jpg` | a JPEG cut in its colour profile | hung | refused |
| `ends-in-its-pixels.jpg` | a JPEG cut in its pixels | refused | refused |
| `long-ends-in-its-pixels.jpg` | a longer JPEG cut in its pixels | refused, after reading past its buffer | refused |
| `too-many-colours.bmp` | a BMP whose header says 4294902015 colours | hung | not taken |
| `300-colours.bmp` | a BMP with more colours than its pixels can use | loaded | loaded, the same |
| `pixels-past-its-colours.bmp` | a BMP with pixels that name no colour of its table | loaded, one pixel from stray memory (97,99,32) | loaded, that pixel 0 |
| `rle-without-colours.bmp` | an RLE BMP with no colour table | crashed | loaded, no colours |
| `very-wide.bmp` | a whole RLE BMP 524,292 pixels wide | crashed (signal 11) | loaded |
| `very-tall.bmp` | an RLE BMP 120,000,000 pixels high | crashed | not taken |
| `last-block-too-long.gif` | a GIF whose last block runs past its end | hung | refused |
| `ends-in-an-extension.gif` | a GIF cut where its first extension starts | crashed | refused |
| `ends-after-its-pixels.gif` | a GIF without its last 2 bytes | refused | refused |
| `ends-early.xbm` | an XBM cut after its first pixel byte | crashed | not taken |
| `ends-early.xpm` | an XPM cut after its first line | crashed | not taken |

"Refused": the image keeps the data but `the imageData` fails, as for any
picture the engine cannot decode. The test prints a refused picture's size
and number of frames: where its header could not be read they are 0 (in
7.4.5 they were whatever the memory held: `ends-in-a-table.jpg` was
29541 by 25458 in one run, and the GIFs had hundreds of millions of
frames). "Not taken": the image does not take the
data at all.

## Found by fuzzing OXTB7

The second set is OXTB7's own: what `tools/ci/fuzz_import.py` found in its
first run on the 7.4.5 engine (December 2026), one file for each cause, as
the fuzzer made it. `whole.xpm` and `whole.ppm` are undamaged. Fixed in
`engine/src/ibmp.cpp`, `imagebitmap.cpp`, `igif.cpp`,
`image_rep_encoded.cpp` and `thirdparty/libgif/src/dgif_lib.c`.

| File | What it is | 7.4.5 | Now |
| --- | --- | --- | --- |
| `whole.xpm`, `whole.ppm` | whole pictures | loaded | loaded, the same pixels |
| `cut-in-its-first-line.xpm` | the first 8 bytes of an XPM | crashed | not taken |
| `old-style-without-a-name.xpm` | an XPM whose first line is not XPM 3's, with no `_format` line | crashed | not taken |
| `negative-width.xpm`, `negative-colours.xpm` | XPMs whose header gives a negative width or number of colours | not taken | not taken |
| `24-bit-very-wide.bmp` | a 24-bit BMP 536,870,915 pixels wide (more than 4 GiB of pixels) | crashed | not taken |
| `1-bit-very-tall.bmp` | a 1-bit BMP 268,435,456 pixels high | crashed | not taken |
| `rle-height-minus-one.bmp` | an RLE BMP with a height of -1 | crashed (abort) | not taken |
| `rle-negative-width.bmp` | an RLE BMP with a negative width | crashed (abort) | not taken |
| `rle-very-tall-odd-depth.bmp` | an RLE BMP 285,212,674 pixels high | crashed | not taken |
| `extension-without-data.gif` | a GIF with an extension that has no data block | crashed | refused |
| `no-pictures.gif` | a GIF that ends before its first picture | crashed | refused |
| `greatest-value-0.ppm`, `.pgm` | NetPBM pictures whose greatest value is 0 | hung (a division by zero) | not taken |
