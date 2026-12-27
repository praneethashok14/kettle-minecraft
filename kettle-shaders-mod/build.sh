#!/bin/bash
# Builds dist/kettle-shaders-mod-1.0.0+mc26.4.jar. Needs JDK 25.
# Set CP to a classpath with the Minecraft 26.4.1 client and its libraries, Fabric Loader, MixinExtras, Iris 1.12.5 and Sodium 0.9.4.
set -e
cd "$(dirname "$0")"
: "${CP:?Set CP to the compile classpath, see the top of this file}"
rm -rf out && mkdir -p out dist
javac --release 25 -proc:none -d out -cp "$CP" $(find src -name '*.java')
cp -r res/* out/
jar --create --file dist/kettle-shaders-mod-1.0.0+mc26.4.jar -C out .
