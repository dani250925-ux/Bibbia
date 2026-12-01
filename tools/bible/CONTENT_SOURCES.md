# Bible content provenance and rights

This file records the Phase 2 source review. It is a technical provenance
record, not legal advice. Only entries in `sources.lock.json` may be imported.
An archive hash pins the bytes reviewed; it does not make a mutable upstream
URL immutable or independently establish legal rights.

## Bundled

| Edition | Pinned source | Version and SHA-256 | Rights and attribution |
| --- | --- | --- | --- |
| World English Bible (`engwebp`) | [eBible.org USFM archive](https://ebible.org/Scriptures/engwebp_usfm.zip); [catalog record](https://ebible.org/find/details.php?id=engwebp) | 2020 stable text; archive size 2,908,573 bytes; SHA-256 `a78b49d0faf717d128ff95ed89c237722197eaf70ba4f0c169d708795a43964d` | [eBible.org copyright notice](https://ebible.org/eng-web/copyright.htm) dedicates the text to the public domain and permits copying, redistribution, and reproduction. It says that changed wording must not be called “World English Bible”; the importer changes format and removes non-verse footnote/cross-reference markup, not verse wording. Attribution in the catalog: “World English Bible (2020 stable text); source USFM archive from eBible.org.” No territory restriction is stated by the source; local-law and store-territory review still apply. |

The archive also contains `FRT` front matter and `GLO` glossary material. Neither
is bundled. The importer accepts exactly the 66 canonical scripture books and
rejects unknown USFM book codes. Five verse-number markers have only source
footnotes and no verse wording in this edition: Luke 17:36, Acts 8:37, Acts
15:34, Acts 24:7, and Romans 16:25. The importer preserves their exact
source-noted references and notes as omitted-verse records; it does not invent
verse text or silently close the numbering gaps.

## Blocked candidates

| Requested edition | Evidence reviewed | Decision |
| --- | --- | --- |
| Diodati 1649 | A community repository has a file labelled `Diodati 1649`, pinned at commit [`dcc857cf9cca5110cfa87db03b41ba54687ec99e`](https://github.com/fexh10/zefania-xml-italian-bibles/commit/dcc857cf9cca5110cfa87db03b41ba54687ec99e), direct file [GD1649.xml](https://raw.githubusercontent.com/fexh10/zefania-xml-italian-bibles/dcc857cf9cca5110cfa87db03b41ba54687ec99e/Diodati%201649/GD1649.xml), research-observed SHA-256 `aeafca279fd0920004043035bcb2142c78df8f583863e5745e6532c0ed2f432b`. Its metadata leaves creator and rights blank and does not identify a textual exemplar or redistribution license. [Treccani's biography of Giovanni Diodati](https://www.treccani.it/enciclopedia/giovanni-diodati/) dates the translation to 1607 and Diodati's death to 1649, so the dataset label does not establish which edition it represents. | **Blocked.** Historical public-domain status does not establish the transcription's provenance, edition fidelity, or rights to reproduce and modify this digital file. |
| Riveduta/Luzzi 1927 | No pinned, source-attributed machine-readable copy of the exact requested edition was established. The community repository's [Diodati Riveduta 1924 file](https://github.com/fexh10/zefania-xml-italian-bibles/tree/dcc857cf9cca5110cfa87db03b41ba54687ec99e/Versione%20Diodati%20Riveduta%201924) is a different-labelled edition and has the same provenance/licence gap. [Treccani's Giovanni Luzzi biography](https://www.treccani.it/enciclopedia/giovanni-luzzi/) records 1856–1946 and describes related work, but does not prove that a file is the exact 1927 text or clear digital redistribution. Italy's [Law 633/1941](https://www.normattiva.it/uri-res/N2Ls?urn:nir:stato:legge:1941-04-22;633!vig=) and [EU Directive 2006/116/EC](https://eur-lex.europa.eu/eli/dir/2006/116/oj?locale=en) give a life-plus-70-years baseline; this does not resolve edition identity, co-authorship, separate editorial rights, or every app-store territory. | **Blocked.** Obtain an exact, pinned source and evidence for the text and all editorial contributions before bundling. |
| King James Version (`eng-kjv2006`) | [eBible.org USFM archive](https://ebible.org/Scriptures/eng-kjv2006_usfm.zip); [catalog record](https://ebible.org/find/details.php?id=engkjv). Candidate archive size 2,466,537 bytes; SHA-256 `b6faa67117ccaba49df9e7df224a553f11758ae7c5d58f0f7979e2b73ac4480b`. The source identifies the 1769-standardized text and says it is public domain outside the UK, while requiring permission to print it in the UK or import printed copies there. | **Blocked for this global app build.** The source statement addresses print/import rights and does not settle UK digital reproduction. Do not distribute globally until UK digital rights are cleared or territory-specific packaging is implemented and verified. |

The research and hashes above pin candidate evidence only; blocked candidates
are not downloaded or imported by the build tool. In particular, no Italian
translation is currently bundled.

## Other content classes

- No commentary or cross-reference dataset is bundled; no source with verified
  redistribution rights was approved. `canon.protestant.json` defines the
  stable reference shape only.
- No font files, audio recordings, images, or other media are bundled. The UI
  uses platform fonts.
- Future sources must be added to the lock only after their exact edition,
  source URL/version, archive checksum, rights text, rights holder, attribution,
  territory, modification permission, and bundling permission are recorded.
  The importer fails closed for unapproved or unpinned sources.
