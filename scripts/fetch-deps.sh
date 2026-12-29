#!/bin/sh
# Fetches all open-source build dependencies for Tippwerk:
# - AOSP LatinIME C++ core & dictionaries (Apache 2.0)
# - Prebuilt llama.cpp xcframework (MIT)
# - Helium314 modern German extended dictionary (CC BY 4.0)
# - English DistilGPT-2 Q4_0 GGUF (Apache 2.0)
# - Romanian words (Rospell, MPL 1.1) and frequencies (wordfreq, CC BY-SA 4.0), built into a dictionary
# Note: German GerPT2 Q4_0 (MIT, benjamin/gerpt2) is converted with llama.cpp convert_hf_to_gguf.py.
set -e
cd "$(dirname "$0")/.."

if [ ! -d vendor/aosp-latinime ]; then
  git clone --depth 1 --filter=blob:none --sparse \
    https://android.googlesource.com/platform/packages/inputmethods/LatinIME vendor/aosp-latinime
  git -C vendor/aosp-latinime sparse-checkout set native/jni/src java/res/raw
fi

if [ ! -d vendor-bin/llama.xcframework ]; then
  mkdir -p vendor-bin
  curl -L --fail -o /tmp/llama-xcfw.zip \
    https://github.com/ggml-org/llama.cpp/releases/download/b12633/llama-b12633-xcframework.zip
  echo "d0b199082096fc63c875ef55c4675de09b3d42fa25a0b8d2dba736938c9c9bc6  /tmp/llama-xcfw.zip" | shasum -a 256 -c -
  unzip -oq /tmp/llama-xcfw.zip -d vendor-bin/
  mv vendor-bin/build-apple/llama.xcframework vendor-bin/llama.xcframework
  rmdir vendor-bin/build-apple
  rm -f /tmp/llama-xcfw.zip
fi

mkdir -p models models/open
[ -f models/de_extended.dict ] || curl -L --fail -o models/de_extended.dict \
  https://codeberg.org/Helium314/aosp-dictionaries/raw/branch/main/dictionaries/main_de.dict
[ -f models/open/en_distilgpt2_q4_0.gguf ] || curl -L --fail -o models/open/en_distilgpt2_q4_0.gguf \
  https://huggingface.co/RichardErkhov/distilbert_-_distilgpt2-gguf/resolve/main/distilgpt2.Q4_0.gguf

if [ ! -f models/ro_kibodo.dict ]; then
  python3 -m pip install --quiet --target build/ro-data/python msgpack==1.1.2
  PYTHONPATH=build/ro-data/python python3 scripts/build_ro_dict.py --out models/ro_kibodo.dict
fi

echo "LatinIME source: $(git -C vendor/aosp-latinime rev-parse HEAD)"
shasum -a 256 models/*.dict models/open/*.gguf
echo "Dependencies ready."
