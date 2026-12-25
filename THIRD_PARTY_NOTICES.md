# Third-party notices

What Iris is built on, links, loads and downloads at runtime, with its license.
This file, `LICENSE`, `LICENSE-APACHE-2.0.txt` and
`ONNXRUNTIME-THIRD-PARTY-NOTICES.txt` travel inside every copy of the app, in
`Contents/Resources`.

## The app

Iris is built on [Skyfall](https://github.com/PycKamil/skyfall) 0.3.1,
Copyright (c) 2026 Kamil Pyć, under the MIT License. The notice and the full text
are in `LICENSE`.

## Swift package dependencies

| Package | License | Use |
|---|---|---|
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) (Apple, 1.8.2) | Apache-2.0 | The `skyfall` command line tool; not part of the app |
| [AppUpdater](https://github.com/mxcl/AppUpdater) (Max Howell, 4.2.2) | Unlicense | Linked, but turned off: Iris does not update itself |
| [Version](https://github.com/mxcl/Version) (Max Howell, 2.2.4) | Apache-2.0 | Used by AppUpdater |

## Runtime libraries (bundled, pinned in `config/runtime.lock`)

| Library | Source | License |
|---|---|---|
| `liblitert-lm.dylib` | `litert-lm-nightly 0.21.0.dev20261217` (PyPI) | [Google AI Edge LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM) — Apache-2.0 |
| `libLiteRtDispatch_AppleCoreAI.dylib` | `ai-edge-litert-sdk-apple-coreai-nightly 2.6.0.dev20261218` (PyPI) | Apache-2.0 (Apple Core AI dispatch for LiteRT) |
| `libsherpa-onnx-c-api.dylib`, `libonnxruntime.dylib` | sherpa-onnx 2.0.4 macOS arm64 shared tarball (GitHub release) | [Apache-2.0](https://github.com/k2-fsa/sherpa-onnx/blob/v2.0.4/LICENSE) (bundles [onnxruntime](https://github.com/microsoft/onnxruntime), MIT, Copyright (c) Microsoft Corporation) |

The libraries are shipped as published; the build only signs them again.

### Code compiled into those libraries

The libraries contain code from other projects. For `libonnxruntime.dylib` that
includes protobuf, re2, nlohmann/json, Eigen (MPL-2.0, source at
<https://gitlab.com/libeigen/eigen>), XNNPACK, KleidiAI, cpuinfo, FlatBuffers,
Abseil, SafeInt, Microsoft GSL, Boost and ONNX. Their notices are in
`ONNXRUNTIME-THIRD-PARTY-NOTICES.txt`, the list the onnxruntime project publishes
(the copy from its 1.32.0 package; the library here is 1.28.2).

For the other two there is no such list from their publishers. This one was made
by looking for the names of other projects inside the files, so it may miss some.

| Component | In | License and copyright |
|---|---|---|
| protobuf | LiteRT-LM | BSD-3-Clause, Copyright 2008 Google Inc. All rights reserved. |
| re2 | LiteRT-LM | BSD-3-Clause, Copyright (c) 2009 The RE2 Authors. All rights reserved. |
| XNNPACK | LiteRT-LM | BSD-3-Clause, Copyright (c) Facebook, Inc. and its affiliates. All rights reserved. Copyright 2019 Google LLC |
| antlr4rust and ANTLR | LiteRT-LM | BSD-3-Clause, Copyright (c) 2020-2021 Konstantin Anisimov. All rights reserved. Copyright (c) 2012-2017 The ANTLR Project. All rights reserved. |
| KISS FFT | sherpa-onnx | BSD-3-Clause, Copyright (c) 2003-2010 Mark Borgerding. All rights reserved. |
| cpuinfo | LiteRT-LM | BSD-2-Clause, Copyright (c) 2019 Google LLC, Copyright (c) 2017-2018 Facebook Inc., Copyright (C) 2012-2017 Georgia Institute of Technology, Copyright (C) 2010-2012 Marat Dukhan |
| Darts-clone | both | BSD-2-Clause, Copyright (c) 2008-2014, Susumu Yata. All rights reserved. |
| fastcluster (hclust-cpp) | sherpa-onnx | BSD-2-Clause, © 2011 Daniel Müllner, © 2018 Christoph Dalitz |
| nlohmann/json | both | MIT, Copyright (c) 2013-2026 Niels Lohmann |
| llguidance, toktrie, derivre | LiteRT-LM | MIT, Copyright (c) Microsoft Corporation. |
| fancy-regex | LiteRT-LM | MIT, Copyright 2015 The Fancy Regex Authors. |
| aho-corasick, memchr | LiteRT-LM | MIT, Copyright (c) 2015 Andrew Gallant |
| zmij | LiteRT-LM | MIT, by David Tolnay |
| FP16 | LiteRT-LM | MIT, Copyright (c) 2017 Facebook Inc., Copyright (c) 2017 Georgia Institute of Technology, Copyright 2019 Google LLC |
| stb_image | LiteRT-LM | MIT, Copyright (c) 2017 Sean Barrett |
| utf8proc | sherpa-onnx | MIT, Copyright © 2014-2021 by Steven G. Johnson, Jiahao Chen, Tony Kelman, Jonas Fonseca, and other contributors listed in the git history; Copyright (c) 2009, 2013 Public Software Group e. V., Berlin, Germany. Its Unicode data: Copyright (c) 1991-2007 Unicode, Inc., under the Unicode terms below |
| miniaudio | LiteRT-LM | Public domain (Unlicense), by David Reid |
| Abseil, TensorFlow Lite, ML Drift, SentencePiece, Highway, ruy, FlatBuffers, TCMalloc, Hugging Face tokenizers, spm_precompiled, MiniJinja | LiteRT-LM | Apache-2.0 |
| ahash, anyhow, base64, bit-set, bit-vec, chrono, crossbeam, cxx, daachorse, dary_heap, hashbrown, indexmap, itoa, lazy_static, murmur3, once_cell, parking_lot, rand, rayon, regex, rustc-demangle, serde, serde_json, smallvec, unicode-normalization, unicode-segmentation | LiteRT-LM | Offered under MIT or Apache-2.0; used here under Apache-2.0 |
| OpenFst, kaldifst, kaldi-decoder, kaldi-hmm-gmm, kaldi-native-fbank, kaldi-native-io, simple-sentencepiece | sherpa-onnx | Apache-2.0 |

## Models (downloaded by onboarding, pinned in `config/models.lock`)

**Iris Chef's Kiss** is the name Iris gives its language model. The model is
Gemma 4 E2B by Google, fine-tuned by Kamil Pyć and published as
[gemma-4-E2B-skyfall-coreai](https://huggingface.co/KamilPyc/gemma-4-E2B-skyfall-coreai).
Iris downloads that file as published and does not change it. It is a community
fine-tune, not an official Google release.

| Model | License |
|---|---|
| Iris Chef's Kiss: `gemma-4-E2B-skyfall_coreai_4k.litertlm` by Kamil Pyć (Core AI, 4k context), a fine-tune of Google's `google/gemma-4-E2B-it-qat-mobile-transformers` | [Apache-2.0](https://huggingface.co/KamilPyc/gemma-4-E2B-skyfall-coreai#licence) |
| [Parakeet TDT 0.6B v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) by NVIDIA, converted to int8 ONNX by the sherpa-onnx project ([files](https://huggingface.co/csukuangfj/sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8/tree/47ae16ffe8296c615b38407145d645adf5f9e8c0)) | [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) (weights), Apache-2.0 (packaging) |
| Silero VAD v5 | [MIT](https://github.com/snakers4/silero-vad/blob/master/LICENSE), Copyright (c) 2020-present Silero Team |

SHA-256 of every artifact above: `config/models.lock`, `config/runtime.lock`
and `bench/voice/ASSETS.md`.

## System components (not distributed)

- macOS frameworks: ScreenCaptureKit, ApplicationServices (AX), Speech /
  SpeechAnalyzer, AVFoundation, AppKit, Combine.
- The `say`(1) system voices (Samantha, Daniel, Sandy) used to synthesize the
  540 voice fixtures in `bench/voice/` — regenerated locally by
  `scripts/make_voice_wavs.sh`, not distributed.

## License texts

**Apache License 2.0**, for the items marked Apache-2.0 above: the full text is in
`LICENSE-APACHE-2.0.txt`.

**MIT License**, for onnxruntime (Copyright (c) Microsoft Corporation), Silero
VAD (Copyright (c) 2020-present Silero Team) and the items marked MIT above, each
with the copyright line given there:

> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

**BSD 3-Clause License**, for the items marked BSD-3-Clause above:

> Redistribution and use in source and binary forms, with or without modification,
> are permitted provided that the following conditions are met:
>
> 1. Redistributions of source code must retain the above copyright notice, this
>    list of conditions and the following disclaimer.
> 2. Redistributions in binary form must reproduce the above copyright notice,
>    this list of conditions and the following disclaimer in the documentation
>    and/or other materials provided with the distribution.
> 3. Neither the name of the copyright holder nor the names of its contributors may
>    be used to endorse or promote products derived from this software without
>    specific prior written permission.
>
> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
> ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
> WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
> DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR
> ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
> (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
> LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
> ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
> (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
> SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

**BSD 2-Clause License**, for the items marked BSD-2-Clause above:

> Redistribution and use in source and binary forms, with or without modification,
> are permitted provided that the following conditions are met:
>
> 1. Redistributions of source code must retain the above copyright notice, this
>    list of conditions and the following disclaimer.
> 2. Redistributions in binary form must reproduce the above copyright notice,
>    this list of conditions and the following disclaimer in the documentation
>    and/or other materials provided with the distribution.
>
> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
> ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
> WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
> DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR
> ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
> (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
> LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
> ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
> (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
> SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

**Unicode terms**, for the Unicode data in utf8proc:

> Permission is hereby granted, free of charge, to any person obtaining a
> copy of the Unicode data files and any associated documentation (the "Data
> Files") or Unicode software and any associated documentation (the
> "Software") to deal in the Data Files or Software without restriction,
> including without limitation the rights to use, copy, modify, merge,
> publish, distribute, and/or sell copies of the Data Files or Software, and
> to permit persons to whom the Data Files or Software are furnished to do
> so, provided that (a) the above copyright notice(s) and this permission
> notice appear with all copies of the Data Files or Software, (b) both the
> above copyright notice(s) and this permission notice appear in associated
> documentation, and (c) there is clear notice in each modified Data File or
> in the Software as well as in the documentation associated with the Data
> File(s) or Software that the data or software has been modified.
>
> THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
> KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
> MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
> THIRD PARTY RIGHTS. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS
> INCLUDED IN THIS NOTICE BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR
> CONSEQUENTIAL DAMAGES, OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF
> USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
> TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR
> PERFORMANCE OF THE DATA FILES OR SOFTWARE.
>
> Except as contained in this notice, the name of a copyright holder shall
> not be used in advertising or otherwise to promote the sale, use or other
> dealings in these Data Files or Software without prior written
> authorization of the copyright holder.
>
> Unicode and the Unicode logo are trademarks of Unicode, Inc., and may be
> registered in some jurisdictions. All other trademarks and registered
> trademarks mentioned herein are the property of their respective owners.
