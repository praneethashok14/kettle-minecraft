#!/bin/bash
# Builds KettleShaders-<version>.zip
cd "$(dirname "$0")"; V=${1:-1.0}; python3 generate.py; mkdir -p dist; rm -f "dist/KettleShaders-$V.zip"
zip -qr "dist/KettleShaders-$V.zip" shaders LICENSE.txt README.txt
