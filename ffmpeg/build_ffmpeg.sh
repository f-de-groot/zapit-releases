#!/bin/bash
#
# Builds FFmpeg (LGPL, only the audio decoders dca, truehd, mlp, ac3 and eac3) and the Media3 JNI layer
# (libffmpegJNI.so) for armeabi-v7a and arm64-v8a, and puts the .so files in ../src/main/jniLibs.
#
# Derived from libraries/decoder_ffmpeg/src/main/jni/build_ffmpeg.sh in Media3 1.11.1 (Apache 2.0, Copyright (C) 2019
# The Android Open Source Project). Differences:
# - --enable-shared/--disable-static: FFmpeg becomes shared libraries (libavutil, libswresample, libavcodec), so that
#   FFmpeg (LGPL) stays separate and replaceable in the APK. No --enable-gpl, no --enable-nonfree.
# - Only armeabi-v7a and arm64-v8a.
# - The JNI layer is built here too (CMake + Ninja with the NDK toolchain), so Gradle does not have to compile anything.
# - Runs on Linux, macOS and Git Bash on Windows (HOST_PLATFORM windows-x86_64; make and ninja from the SDK).
#
# Usage:
#   ./build_ffmpeg.sh <NDK_PATH> <HOST_PLATFORM> <FFMPEG_SRC> <CMAKE_BIN_DIR>
#     NDK_PATH       e.g. $ANDROID_HOME/ndk/30.0.16248370
#     HOST_PLATFORM  linux-x86_64, darwin-x86_64 or windows-x86_64
#     FFMPEG_SRC     a clean FFmpeg checkout (git clone --depth 1 --branch n7.1.5 https://git.ffmpeg.org/ffmpeg.git)
#     CMAKE_BIN_DIR  directory with cmake and ninja, e.g. $ANDROID_HOME/cmake/4.1.2/bin
set -eu

NDK_PATH="$1"
HOST_PLATFORM="$2"
FFMPEG_SRC="$3"
CMAKE_BIN_DIR="$4"
ANDROID_ABI=28 # = minSdk of the app
ENABLED_DECODERS=(dca truehd mlp ac3 eac3)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
JNI_LIBS_DIR="${SCRIPT_DIR}/../src/main/jniLibs"
WORK_DIR="${FFMPEG_SRC}/android-build"
JOBS="$(nproc 2> /dev/null || sysctl -n hw.ncpu 2> /dev/null || echo 4)"

# Native Windows programs (cmake.exe, ninja.exe) get Windows paths; nothing changes on Linux/macOS.
native_path() {
    if command -v cygpath > /dev/null; then cygpath -m "$1"; else echo "$1"; fi
}

TOOLCHAIN_PREFIX="${NDK_PATH}/toolchains/llvm/prebuilt/${HOST_PLATFORM}/bin"
if [[ ! -d "${TOOLCHAIN_PREFIX}" ]]; then
    echo "Please set correct NDK_PATH, $NDK_PATH is incorrect"
    exit 1
fi

HOST_OPTIONS=""
if [[ "${HOST_PLATFORM}" == windows-* ]]; then
    MAKE="${NDK_PATH}/prebuilt/${HOST_PLATFORM}/bin/make.exe"
    # Git Bash inherits TMPDIR as a Windows path (C:\...); configure cannot create test files there.
    export TMPDIR="${WORK_DIR}/tmp"
    mkdir -p "${TMPDIR}"
    # configure requires a host compiler (C11), but with these options make builds no host programs at all (they only
    # exist for --enable-hardcoded-tables and the tests). Windows has no gcc here; the NDK clang for x86_64 passes
    # the configure checks, and what it builds is never run.
    HOST_OPTIONS="--host-cc=${TOOLCHAIN_PREFIX}/x86_64-linux-android${ANDROID_ABI}-clang"
else
    MAKE=make
fi

COMMON_OPTIONS="
    --target-os=android
    --disable-static
    --enable-shared
    --disable-doc
    --disable-programs
    --disable-everything
    --disable-avdevice
    --disable-avformat
    --disable-swscale
    --disable-postproc
    --disable-avfilter
    --disable-symver
    --enable-swresample
    --extra-ldexeflags=-pie
    --disable-v4l2-m2m
    --disable-vulkan
    ${HOST_OPTIONS}
    "

for decoder in "${ENABLED_DECODERS[@]}"; do
    COMMON_OPTIONS="${COMMON_OPTIONS} --enable-decoder=${decoder}"
done

# $1 = ABI, other arguments = configure options for that ABI.
build_abi() {
    local abi="$1"
    shift
    local libdir="android-libs/${abi}"

    cd "${FFMPEG_SRC}"
    ./configure \
        --libdir="${libdir}" \
        --nm="${TOOLCHAIN_PREFIX}/llvm-nm" \
        --ar="${TOOLCHAIN_PREFIX}/llvm-ar" \
        --ranlib="${TOOLCHAIN_PREFIX}/llvm-ranlib" \
        --strip="${TOOLCHAIN_PREFIX}/llvm-strip" \
        "$@" \
        ${COMMON_OPTIONS}
    "${MAKE}" -j"${JOBS}"
    "${MAKE}" install-libs # installs stripped (llvm-strip)

    # The JNI layer, with the headers of this configure run (avconfig.h, ffversion.h).
    local cmake_build="${WORK_DIR}/jni-${abi}"
    rm -rf "${cmake_build}"
    "${CMAKE_BIN_DIR}/cmake" \
        -S "$(native_path "${SCRIPT_DIR}")" \
        -B "$(native_path "${cmake_build}")" \
        -G Ninja \
        -DCMAKE_MAKE_PROGRAM="$(native_path "${CMAKE_BIN_DIR}/ninja")" \
        -DCMAKE_TOOLCHAIN_FILE="$(native_path "${NDK_PATH}/build/cmake/android.toolchain.cmake")" \
        -DANDROID_ABI="${abi}" \
        -DANDROID_PLATFORM="android-${ANDROID_ABI}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DFFMPEG_LOCATION="$(native_path "${FFMPEG_SRC}")" \
        -DFFMPEG_LIBS="$(native_path "${FFMPEG_SRC}/${libdir}")"
    "${CMAKE_BIN_DIR}/cmake" --build "$(native_path "${cmake_build}")"

    local out="${JNI_LIBS_DIR}/${abi}"
    rm -rf "${out}"
    mkdir -p "${out}"
    cp "${FFMPEG_SRC}/${libdir}"/lib{avutil,swresample,avcodec}.so "${out}/"
    cp "${cmake_build}/libffmpegJNI.so" "${out}/"
    # Stripped in the repo: CI has no NDK, so Gradle cannot do it there.
    "${TOOLCHAIN_PREFIX}/llvm-strip" --strip-unneeded "${out}/libffmpegJNI.so"

    "${MAKE}" clean
}

mkdir -p "${WORK_DIR}"

build_abi armeabi-v7a \
    --arch=arm \
    --cpu=armv7-a \
    --cross-prefix="${TOOLCHAIN_PREFIX}/armv7a-linux-androideabi${ANDROID_ABI}-" \
    --extra-cflags="-march=armv7-a -mfloat-abi=softfp" \
    --extra-ldflags="-Wl,--fix-cortex-a8"

build_abi arm64-v8a \
    --arch=aarch64 \
    --cpu=armv8-a \
    --cross-prefix="${TOOLCHAIN_PREFIX}/aarch64-linux-android${ANDROID_ABI}-"

echo "Done:"
ls -l "${JNI_LIBS_DIR}"/*
