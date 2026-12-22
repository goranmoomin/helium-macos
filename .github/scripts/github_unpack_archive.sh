#!/bin/bash -eux

# Unpacking script for GitHub Actions

echo "Checking sha256sum of archive:"
sha256sum -c sums.txt

_src_dir="$PWD/build/src"
ls -lrt

mkdir -p build
echo "Extracting build archive"
if ls build_src.tar.zst.part.* >/dev/null 2>&1; then
  cat build_src.tar.zst.part.* | tar -C build -xf -
  rm -f build_src.tar.zst.part.*
else
  tar -C build -xf build_src.tar.zst
  rm -f build_src.tar.zst
fi

sudo df -h
sudo du -hs "$_src_dir"
