#!/bin/sh
# Build dist/bottle-sipper_<version>_all.deb. Dependencies are bundled privately,
# so the distro's python3-bottle / python3-cheroot versions don't matter.
set -eu
cd "$(dirname "$0")/.."
VERSION=$(sed -n "s/^__version__ = '\(.*\)'/\1/p" sipper_core/metadata.py)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
ROOT="$WORK/root"
LIB="$ROOT/usr/lib/bottle-sipper"
mkdir -p "$LIB" "$ROOT/usr/bin" "$ROOT/DEBIAN" "$ROOT/usr/share/doc/bottle-sipper" dist

python3 -m venv "$WORK/venv"
"$WORK/venv/bin/pip" install -q --upgrade pip
# backports.tarfile is needed on Python < 3.12, whatever the build host runs.
"$WORK/venv/bin/pip" install -q --no-compile --target "$LIB" . backports.tarfile

# The PyPI argparse would shadow the stdlib one; setuptools comes from apt.
rm -rf "$LIB"/argparse* "$LIB"/setuptools* "$LIB"/pkg_resources "$LIB"/_distutils_hack \
       "$LIB"/distutils-precedence.pth "$LIB"/bin "$LIB"/test
if find "$LIB" -name '*.so' | grep -q .; then
    echo "compiled extension found; package is no longer Architecture: all" >&2
    exit 1
fi

# sipper.py does its work under __main__, so run it as a module.
cat > "$ROOT/usr/bin/sipper" <<'PY'
#!/usr/bin/python3 -I
import runpy
import sys

sys.path.insert(0, "/usr/lib/bottle-sipper")
sys.dont_write_bytecode = True
runpy.run_module("sipper", run_name="__main__", alter_sys=True)
PY
chmod 755 "$ROOT/usr/bin/sipper"
ln -s sipper "$ROOT/usr/bin/bottle-sipper"
cp LICENSE "$ROOT/usr/share/doc/bottle-sipper/copyright"

cat > "$ROOT/DEBIAN/control" <<CTL
Package: bottle-sipper
Version: $VERSION
Section: web
Priority: optional
Architecture: all
Depends: python3 (>= 3.9), python3-pkg-resources
Maintainer: Paul Gundarapu <leogps@outlook.com>
Homepage: https://github.com/leogps/bottle-sipper
Bugs: https://github.com/leogps/bottle-sipper/issues
Description: Zero-configuration command-line static HTTP server
 Sipper serves a directory over HTTP/HTTPS, with search, media templates,
 basic auth, gzip and WebDAV support.
CTL

chmod -R u=rwX,go=rX "$ROOT"
dpkg-deb --root-owner-group --build "$ROOT" "dist/bottle-sipper_${VERSION}_all.deb"
