#!/usr/bin/env bash
#
# Builds Git libraries for 64-bit Android with memory pages of 16 KB, which
# Google Play requires. The ones in git2dart_binaries 1.14.1 are for 4 KB.
# Remove this script when the package has libraries for 16 KB.
#
# Versions are the same as in the package, except for fixes of OpenSSL.

set -euo pipefail

readonly OPENSSL_VERSION=3.0.22
readonly OPENSSL_SUM=67ebca7e50d17383028045486653492195b83db95f8558709701bb47b5c1ef81
readonly LIBSSH2_VERSION=1.11.1
readonly LIBSSH2_SUM=d9ec76cbe34db98eec3539fe2c899d26b0c837cb3eb466a56b0f109cabf658f7
readonly LIBGIT2_VERSION=1.9.7
readonly LIBGIT2_SUM=1a4fbe7589e814777ae76b64734ad80f4ecad22cd33a22682a2aaea4ae5375e7

readonly NDK_VERSION=28.2.13676358
readonly API_LEVEL=24
readonly PAGE_FLAG=-Wl,-z,max-page-size=16384

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly root
readonly work="${root}/build/git_libraries"
readonly output="${root}/android/app/src/main/jniLibs"

fail() {
    echo "build_git_libraries: ${1}" >&2
    exit 1
}

find_tools() {
    case "$(uname -s)" in
        Darwin)
            sdk="${ANDROID_HOME:-${HOME}/Library/Android/sdk}"
            host=darwin-x86_64
            cores="$(sysctl -n hw.ncpu)"
            ;;
        Linux)
            sdk="${ANDROID_HOME:-${HOME}/Android/Sdk}"
            host=linux-x86_64
            cores="$(nproc)"
            ;;
        *) fail "use macOS or Linux" ;;
    esac
    # Two architectures are built at the same time.
    jobs=$((cores > 2 ? cores / 2 : 1))
    # Otherwise CMake finds libraries of this computer.
    export PKG_CONFIG_LIBDIR="${work}/none"
    export ANDROID_NDK_ROOT="${sdk}/ndk/${NDK_VERSION}"
    llvm="${ANDROID_NDK_ROOT}/toolchains/llvm/prebuilt/${host}/bin"
    [[ -d "${llvm}" ]] || fail "install NDK ${NDK_VERSION} in Android Studio"
    cmake="$(command -v cmake || find "${sdk}/cmake" -path '*/bin/cmake' 2>/dev/null | sort | tail -1)"
    [[ -n "${cmake}" ]] || fail "install CMake in Android Studio"
}

# Arguments: the file name, the address, the expected sum.
download() {
    local file="${work}/${1}"
    [[ -f "${file}" ]] || curl --fail --silent --show-error --location --output "${file}" "${2}"
    echo "${3}  ${file}" | shasum -a 256 --check --quiet || {
        rm -f "${file}"
        fail "${1} has a wrong sum"
    }
}

# Arguments: the directory of sources, the prefix, the ABI, other options.
build_with_cmake() {
    local source="${1}" prefix="${2}" abi="${3}"
    shift 3
    "${cmake}" -S "${source}" -B "${source}/bld" -G "Unix Makefiles" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_TOOLCHAIN_FILE="${ANDROID_NDK_ROOT}/build/cmake/android.toolchain.cmake" \
        -DANDROID_ABI="${abi}" \
        -DANDROID_PLATFORM="android-${API_LEVEL}" \
        -DCMAKE_SHARED_LINKER_FLAGS="${PAGE_FLAG}" \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DBUILD_SHARED_LIBS=ON \
        -DOPENSSL_ROOT_DIR="${prefix}" \
        -DOPENSSL_INCLUDE_DIR="${prefix}/include" \
        -DOPENSSL_SSL_LIBRARY="${prefix}/lib/libssl.so" \
        -DOPENSSL_CRYPTO_LIBRARY="${prefix}/lib/libcrypto.so" \
        "$@"
    "${cmake}" --build "${source}/bld" --target install -- -j"${jobs}"
}

# Arguments: the ABI, the name of the target in OpenSSL.
build() {
    local abi="${1}" target="${2}"
    local dir="${work}/${abi}"
    local prefix="${dir}/install"
    rm -rf "${dir}"
    mkdir -p "${prefix}"
    local archive
    for archive in openssl libssh2 libgit2; do
        tar -xzf "${work}/${archive}.tar.gz" -C "${dir}"
    done

    (
        cd "${dir}/openssl-${OPENSSL_VERSION}"
        export PATH="${llvm}:${PATH}"
        ./Configure "${target}" "-D__ANDROID_API__=${API_LEVEL}" \
            --prefix="${prefix}" --libdir=lib no-tests shared "${PAGE_FLAG}"
        make -j"${jobs}" build_libs
        make install_dev
    )
    build_with_cmake "${dir}/libssh2-${LIBSSH2_VERSION}" "${prefix}" "${abi}" \
        -DCRYPTO_BACKEND=OpenSSL -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF
    build_with_cmake "${dir}/libgit2-${LIBGIT2_VERSION}" "${prefix}" "${abi}" \
        -DBUILD_TESTS=OFF -DBUILD_CLI=OFF \
        -DUSE_SSH=libssh2 -DUSE_HTTPS=OpenSSL -DEXPERIMENTAL_SHA256=ON \
        -DLIBSSH2_INCLUDE_DIR="${prefix}/include" \
        -DLIBSSH2_LIBRARY="${prefix}/lib/libssh2.so"

    mkdir -p "${output}/${abi}"
    local name source
    for name in libcrypto libssl libssh2 libgit2; do
        source="${prefix}/lib/${name}.so"
        # The package expects this file under the usual name.
        [[ "${name}" == libgit2 ]] && source="${prefix}/lib/libgit2-experimental.so"
        "${llvm}/llvm-strip" --strip-unneeded -o "${output}/${abi}/${name}.so" "${source}"
        check_pages "${output}/${abi}/${name}.so"
    done
}

check_pages() {
    local sizes
    sizes="$("${llvm}/llvm-readelf" --program-headers --wide "${1}" | awk '$1 == "LOAD" {print $NF}' | sort -u)"
    [[ "${sizes}" == 0x4000 ]] || fail "${1} has pages of ${sizes}"
}

main() {
    find_tools
    mkdir -p "${work}"
    download openssl.tar.gz "https://github.com/openssl/openssl/releases/download/openssl-${OPENSSL_VERSION}/openssl-${OPENSSL_VERSION}.tar.gz" "${OPENSSL_SUM}"
    download libssh2.tar.gz "https://github.com/libssh2/libssh2/releases/download/libssh2-${LIBSSH2_VERSION}/libssh2-${LIBSSH2_VERSION}.tar.gz" "${LIBSSH2_SUM}"
    download libgit2.tar.gz "https://github.com/libgit2/libgit2/archive/refs/tags/v${LIBGIT2_VERSION}.tar.gz" "${LIBGIT2_SUM}"

    echo "Building, logs are in ${work}"
    local first second status=0
    build arm64-v8a android-arm64 >"${work}/arm64-v8a.log" 2>&1 &
    first=$!
    build x86_64 android-x86_64 >"${work}/x86_64.log" 2>&1 &
    second=$!
    wait "${first}" || { tail -20 "${work}/arm64-v8a.log" >&2; status=1; }
    wait "${second}" || { tail -20 "${work}/x86_64.log" >&2; status=1; }
    ((status == 0)) || fail "a library is not built"
    echo "Libraries are in ${output}"
}

main "$@"
