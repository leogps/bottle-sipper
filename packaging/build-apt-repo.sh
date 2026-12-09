#!/bin/sh
# Turn dist/*.deb into a signed flat apt repository.
# Usage: GPG_KEY_ID=<id> packaging/build-apt-repo.sh <output-dir>
set -eu
cd "$(dirname "$0")/.."
OUT=$1
mkdir -p "$OUT"
cp dist/*.deb "$OUT"/
cd "$OUT"
apt-ftparchive packages . > Packages
gzip -9kf Packages
rm -f Release InRelease Release.gpg
apt-ftparchive -o APT::FTPArchive::Release::Origin=bottle-sipper release . > ../Release.tmp
mv ../Release.tmp Release
gpg --batch --yes -u "$GPG_KEY_ID" --clearsign -o InRelease Release
gpg --batch --yes -u "$GPG_KEY_ID" -abs -o Release.gpg Release
gpg --batch --yes --export "$GPG_KEY_ID" > bottle-sipper.gpg
