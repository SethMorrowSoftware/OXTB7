# Licences of the prebuilt libraries

`tools/prebuilts.py` downloads prebuilt copies of these libraries, which
OXTB7's engines link statically. Their licences:

| Library | Version in the current set | Licence |
|---|---|---|
| OpenSSL | 1.1.1g or 1.1.1w, by platform | [OpenSSL-1.1.1.txt](OpenSSL-1.1.1.txt) (OpenSSL and SSLeay licences) |
| Curl | 7.51.0 to 7.88.1, by platform | [curl.txt](curl.txt) |
| ICU | 58.2 | [ICU-58.txt](ICU-58.txt) |

The current set is the one OXT Lite 7 was built with. OpenSSL 1.1.1 has been
past its end of life since September 2023, so replacing these libraries with
ones built from current sources (OpenSSL 3, Curl 8, a current ICU) is the
next security step for OXTB7. Binaries built with them should be treated as
development builds until then.
