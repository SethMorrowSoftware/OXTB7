# Damaged stack files

Input for `tests/smoke/damaged-stacks.lc`, which the server engine runs in
CI. All but the two EPS ones, `no-card.rev` and
`set-index-and-length.livecode` are OXT-Beyond's (its
`tests/lcs-input-files/damaged-stacks`): a mutation fuzzer changed small
stacks of LiveCode's IDE at random, and each is its stack with only the
change that crashed the engine. `button-tagged-as-eps.rev` has the change
that OXTB7's own nightly fuzzing found on 24 December 2026 (in
`revxml/revxmltest.rev`), made in the smaller `revprinterchooser.rev`, and
`eps-of-4-gib.rev` is that file with one length changed. `no-card.rev` has
the change that the fuzzing found on 25 December 2026, one byte of
`lcidlc/test_harness.rev`. `set-index-and-length.livecode` has the fault
that it found on 26 December 2026 (in `revxml/revxmltest.rev`), made by
changing one more byte of `set-index-past-the-end.livecode`, with 16 KB of
zeros after its end (the engine reads an object 16 KB at a time, and
refused a shorter file). Like the stacks they were made from, they are
under the GPL. The fixes are OXT-Beyond's too, ported to OXTB7's engine (`engine/src/objectpropsets.cpp`,
`object.cpp`, `objectstream.cpp`, `cdata.cpp` and `mcio.cpp`); the EPS
ones are in `eps.cpp`, and the one with no card is in `stack3.cpp`.

| File | The damage | OXT Lite 7 | Now |
| --- | --- | --- | --- |
| `button-tagged-as-eps.rev` | a button whose type says it is an EPS object | crashed (its prolog freed twice, when the rest of it could not be read) | refused as corrupted |
| `card-id-with-the-compact-bit.rev` | a card id with its top bit set, which marks compact field text in old stacks | crashed (strtok from no string) | opens, that field empty |
| `effects-on-a-stack.rev` | a stack given bitmap effects and a layerMode, which only a control has | crashed (written over the stack's substacks) | refused as corrupted |
| `eps-of-4-gib.rev` | the button again, and 4,294,967,295 bytes of PostScript in it | crashed (the rest of the file read past the end of an empty block) | refused as corrupted |
| `named-set-first.rev` | a card's named custom property set without the set with no name | crashed (went on through nil) | opens |
| `no-card.rev` | the stack's only card says that it is a group, so the stack has no card | crashed (counting its controls went to its current card, which it did not have) | opens, with an empty card |
| `set-index-and-length.livecode` | the set index of the next file, in an object that says it is 2 GB long | used memory until it was killed (so did OXTB7, which refused the next file by the length the object gave) | refused as corrupted |
| `set-index-past-the-end.livecode` | a custom property set index of 1,836,077,923 | used memory until it was killed | refused as corrupted |
| `unreadable-array-key.livecode` | an array key 2 GB long | refused as corrupted where 2 GB could be had; crashed where it could not (the 32-bit Windows engine, or Linux with its address space limited) | refused as corrupted, before memory is asked for |

The IDE stacks two of them were made from, `revprinterchooser.rev` and
`revrestore.livecode`, open as before; so do all 153 stacks of the IDE
(compared before and after the fixes on Linux x86_64: the same cards,
controls, custom property sets, custom keys, field text and scripts).
