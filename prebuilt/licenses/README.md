# Licences of the prebuilt libraries

`tools/prebuilts.py` downloads prebuilt copies of these libraries, which
OXTB7's engines link statically. Their licences:

| Library | Version in the current set | Licence |
|---|---|---|
| OpenSSL | 3.5.9 (long-term support) | [OpenSSL-3.txt](OpenSSL-3.txt) (Apache License 2.0) |
| Curl | 8.22.0 (Linux and Windows; macOS uses the system's) | [curl.txt](curl.txt) |
| ICU | 58.2 | [ICU-58.txt](ICU-58.txt) |

OpenSSL and curl are built by `tools/build_prebuilts.py` from the official
sources named, with their SHA-256, in `prebuilt/versions/sources`, by the
"Prebuilt libraries" workflow, and so is ICU for the Raspberry Pi 1 and Zero
(ARMv6). ICU for the other platforms is still the set OXT Lite 7 was built
with. The Linux RISC-V folder of the release also still holds the OpenSSL
1.1.1 libraries OXT Lite 7 had: nothing builds that platform yet, and it
needs OpenSSL 3 built for it first.

`ide/Tools/Open Source Licenses.txt`, which every download carries, has these
texts too.
