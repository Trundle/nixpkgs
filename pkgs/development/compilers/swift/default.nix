{ lib, stdenv
, cmake
, coreutils
, glibc
, gccForLibs
, which
, perl
, libedit
, ninja
, pkg-config
, sqlite
, swig
, bash
, libxml2
, clang_12
, python3
, ncurses
, libuuid
, libbsd
, icu
, autoconf
, libtool
, automake
, libblocksruntime
, curl
, rsync
, git
, libgit2
, fetchFromGitHub
, fetchpatch
, findutils
, makeWrapper
, gnumake
, file
}:

let
  version = "5.4.2";

  fetch = { repo, sha256, fetchSubmodules ? false }:
    fetchFromGitHub {
      owner = "apple";
      inherit repo sha256 fetchSubmodules;
      rev = "swift-${version}-RELEASE";
      name = "${repo}-${version}-src";
    };

  sources = {
    llvmProject = fetch {
      repo = "llvm-project";
      sha256 = "lYJhrd/MyAMiOWljsRpE07tF16o4LNnBkb+UKFpq0Jg=";
    };
    indexstore = fetch {
      repo = "indexstore-db";
      sha256 = "w+7YGMoBGYDUQQDvig7y6wisfSfHNNRAsGw0KXCE46o=";
    };
    sourcekit = fetch {
      repo = "sourcekit-lsp";
      sha256 = "7JEtldbvLPv6xpQEXDnXyi8tCpFv5Vcnt1BYTYHaqQo=";
    };
    cmark = fetch {
      repo = "swift-cmark";
      sha256 = "f0BoTs4HYdx/aJ9HIGCWMalhl8PvClWD6R4QK3qSgAw=";
    };
    llbuild = fetch {
      repo = "swift-llbuild";
      sha256 = "8R47eruh1Y+houFqRHRyTeXCImOXJSCEz4GVlVSR+jQ=";
    };
    pm = fetch {
      repo = "swift-package-manager";
      sha256 = "/W/ApbKvMzDtUMb04JiYl4jqsod/iDPor6q3SL+1kRY=";
    };
    xctest = fetch {
      repo = "swift-corelibs-xctest";
      sha256 = "uZCzCfX2RSjKxfGwoakroeqLLvQdAgp19yJkD1BBhgE=";
    };
    foundation = fetch {
      repo = "swift-corelibs-foundation";
      sha256 = "KRGZm9BFx4yF4KxyGu3TmLfrXHRMcWTRjBCeSkVtyss=";
    };
    libdispatch = fetch {
      repo = "swift-corelibs-libdispatch";
      sha256 = "Vzu1dVkePxpnd/y6pgrQcKwaBb7BFecGyYLEniFghug=";
      fetchSubmodules = true;
    };
    swift-argument-parser = fetchFromGitHub rec {
      owner = "apple";
      repo = "swift-argument-parser";
      rev = "0.3.0";
      sha256 = "zeFgAzIR9GitaQlBZ9Fb4poULJO8nYQFCQQp5yw8e5c=";
      name = "${repo}-${rev}-src";
    };
    swift-driver = fetch {
      repo = "swift-driver";
      sha256 = "35g88FM0tQgSOQCJFjx39A0Q3uFV85kNOmdjBccRCMg=";
    };
    swift-format = fetch {
      repo = "swift-format";
      sha256 = "fJxXpe/xCs1bZj3aUp5dUObAy9+XSQLlwUHl2Sk2kJg=";
    };
    swift-syntax = fetch {
      repo = "swift-syntax";
      sha256 = "UjXwwvOh0OKfjEQHsV/z2MuJRO1IMD6h7GeAt1J/Kvk=";
    };
    swift-tools-support-core = fetch {
      repo = "swift-tools-support-core";
      sha256 = "ZPUZMzd5rMUyiEHQg6K3KZd7Q7Npbnrz76dfEicS9R0=";
    };
    swift = fetch {
      repo = "swift";
      sha256 = "e/HUnMxBIqsMK79BePVZOAAbYfScTxGiE2HMevnEM2M=";
    };
    yams = fetchFromGitHub rec {
      owner = "jpsim";
      repo = "Yams";
      rev = "4.0.2";
      sha256 = "cTkCAwxxLc35laOon1ZXXV8eAxX02oDolJyPauhZado=";
      name = "${repo}-${rev}-src";
    };
  };

  pythonWithPackages = python3.withPackages (ps: [
    ps.six
  ]);

  devInputs = [
    curl
    glibc
    icu
    libblocksruntime
    libbsd
    libedit
    libuuid
    libxml2
    ncurses
    sqlite
    swig
  ];

  cmakeFlags = [
    "-DGLIBC_INCLUDE_PATH=${stdenv.cc.libc.dev}/include"
    "-DC_INCLUDE_DIRS=${lib.makeSearchPathOutput "dev" "include" devInputs}:${libxml2.dev}/include/libxml2"
    "-DGCC_INSTALL_PREFIX=${gccForLibs}"
  ];

in
stdenv.mkDerivation {
  name = "swift-${version}";

  nativeBuildInputs = [
    autoconf
    automake
    bash
    cmake
    coreutils
    findutils
    gnumake
    libtool
    makeWrapper
    ninja
    perl
    pkg-config
    pythonWithPackages
    rsync
    which
  ];
  buildInputs = devInputs ++ [
    clang_12
  ];

  # TODO: Revisit what's propagated and how
  propagatedBuildInputs = [
    libgit2
    python3
  ];
  propagatedUserEnvPkgs = [ git pkg-config ];

  hardeningDisable = [ "format" ]; # for LLDB

  unpackPhase = ''
    mkdir src
    cd src
    export SWIFT_SOURCE_ROOT=$PWD

    cp -r ${sources.llvmProject} llvm-project
    cp -r ${sources.indexstore} indexstore-db
    cp -r ${sources.sourcekit} sourcekit-lsp
    cp -r ${sources.cmark} cmark
    cp -r ${sources.llbuild} llbuild
    cp -r ${sources.pm} swiftpm
    cp -r ${sources.xctest} swift-corelibs-xctest
    cp -r ${sources.foundation} swift-corelibs-foundation
    cp -r ${sources.libdispatch} swift-corelibs-libdispatch
    cp -r ${sources.swift-argument-parser} swift-argument-parser
    cp -r ${sources.swift-driver} swift-driver
    cp -r ${sources.swift-format} swift-format
    cp -r ${sources.swift-syntax} swift-syntax
    cp -r ${sources.swift-tools-support-core} swift-tools-support-core
    cp -r ${sources.swift} swift
    cp -r ${sources.yams} yams

    chmod -R u+w .
  '';

  patchPhase = ''
    # Just patch all the things for now, we can focus this later
    patchShebangs $SWIFT_SOURCE_ROOT

    # TODO eliminate use of env.
    find -type f -print0 | xargs -0 sed -i \
      -e 's|/usr/bin/env|${coreutils}/bin/env|g' \
      -e 's|/usr/bin/make|${gnumake}/bin/make|g' \
      -e 's|/bin/mkdir|${coreutils}/bin/mkdir|g' \
      -e 's|/bin/cp|${coreutils}/bin/cp|g' \
      -e 's|/usr/bin/file|${file}/bin/file|g'

    substituteInPlace swift/cmake/modules/SwiftConfigureSDK.cmake \
      --replace '"/usr/include"' "${stdenv.cc.libc.dev}/include"
    substituteInPlace swift/utils/build-script-impl \
      --replace '/usr/include/c++' "${gccForLibs}/include/c++"
    patch -p1 -d swift -i ${./patches/0001-build-presets-linux-don-t-require-using-Ninja.patch}
    patch -p1 -d swift -i ${./patches/0002-build-presets-linux-allow-custom-install-prefix.patch}
    patch -p1 -d swift -i ${./patches/0003-build-presets-linux-don-t-build-extra-libs.patch}
    patch -p1 -d swift -i ${./patches/0004-build-presets-linux-plumb-extra-cmake-options.patch}
    patch -p1 -d swift -i ${./patches/0005-build-presets-linux-no-benchmarks.patch}

    sed -i swift/utils/build-presets.ini \
      -e 's/^test-installable-package$/# \0/' \
      -e 's/^test$/# \0/' \
      -e 's/^validation-test$/# \0/' \
      -e 's/^long-test$/# \0/' \
      -e 's/^stress-test$/# \0/' \
      -e 's/^test-optimized$/# \0/' \
      \
      -e 's/^swift-install-components=autolink.*$/\0;editor-integration/'

    substituteInPlace llvm-project/clang/lib/Driver/ToolChains/Linux.cpp \
      --replace 'SysRoot + "/lib' '"${glibc}/lib" "'
    substituteInPlace llvm-project/clang/lib/Driver/ToolChains/Linux.cpp \
      --replace 'SysRoot + "/usr/lib' '"${glibc}/lib" "'
    patch -p1 -d llvm-project/clang -i ${./patches/llvm-toolchain-dir.patch}
    patch -p1 -d llvm-project/clang -i ${./purity.patch}

    # Workaround hardcoded dep on "libcurses" (vs "libncurses"):
    find llbuild -name CMakeLists.txt -exec sed -i 's/curses/ncurses/' {} \;
    # uuid.h is not part of glibc, but of libuuid
    sed -i 's|''${GLIBC_INCLUDE_PATH}/uuid/uuid.h|${libuuid.dev}/include/uuid/uuid.h|' swift/stdlib/public/Platform/glibc.modulemap.gyb

    PREFIX=''${out/#\/}
    substituteInPlace indexstore-db/Utilities/build-script-helper.py \
      --replace usr "$PREFIX"
    substituteInPlace sourcekit-lsp/Utilities/build-script-helper.py \
      --replace usr "$PREFIX"
    substituteInPlace swift-corelibs-xctest/build_script.py \
      --replace usr "$PREFIX"
    substituteInPlace swift-corelibs-foundation/CoreFoundation/PlugIn.subproj/CFBundle_InfoPlist.c \
      --replace "if !TARGET_OS_ANDROID" "if TARGET_OS_MAC || TARGET_OS_BSD"
    substituteInPlace swift-corelibs-foundation/CoreFoundation/PlugIn.subproj/CFBundle_Resources.c \
      --replace "if !TARGET_OS_ANDROID" "if TARGET_OS_MAC || TARGET_OS_BSD"
  '';

  configurePhase = ''
    cd ..

    mkdir build install
    export SWIFT_BUILD_ROOT=$PWD/build
    export SWIFT_INSTALL_DIR=$PWD/install

    export INSTALLABLE_PACKAGE=$PWD/swift.tar.gz
    export NIX_ENFORCE_PURITY=

    cd $SWIFT_BUILD_ROOT
  '';

  buildPhase = ''
    # explicitly include C++ headers to prevent errors where stdlib.h is not found from cstdlib
    export NIX_CFLAGS_COMPILE="$(< ${clang_12}/nix-support/libcxx-cxxflags) $NIX_CFLAGS_COMPILE"
    # During the Swift build, a full local LLVM build is performed and the resulting clang is invoked.
    # This compiler is not using the Nix wrappers, so it needs some help to find things.
    export NIX_LDFLAGS_BEFORE="-rpath ${gccForLibs.lib}/lib -L${gccForLibs.lib}/lib $NIX_LDFLAGS_BEFORE"
    # However, we want to use the wrapped compiler whenever possible.
    export CC="${clang_12}/bin/clang"

    # fix for https://bugs.llvm.org/show_bug.cgi?id=39743
    # see also https://forums.swift.org/t/18138/15
    export CCC_OVERRIDE_OPTIONS="#x-fmodules s/-fmodules-cache-path.*//"

    $SWIFT_SOURCE_ROOT/swift/utils/build-script \
      --preset=buildbot_linux \
      installable_package=$INSTALLABLE_PACKAGE \
      install_prefix=$out \
      install_destdir=$SWIFT_INSTALL_DIR \
      extra_cmake_options="${lib.concatStringsSep "," cmakeFlags}"
  '';

  doCheck = true;

  checkInputs = [ file ];

  checkPhase = ''
    # FIXME: disable non-working tests
    rm $SWIFT_SOURCE_ROOT/swift/test/Driver/static-stdlib-linux.swift  # static linkage of libatomic.a complains about missing PIC
    rm $SWIFT_SOURCE_ROOT/swift/validation-test/Python/build_swift.swift  # install_prefix not passed properly

    # match the swift wrapper in the install phase
    export LIBRARY_PATH=${icu}/lib:${libuuid.out}/lib

    checkTarget=check-swift-all
    ninjaFlags='-C buildbot_linux/swift-${stdenv.hostPlatform.parsed.kernel.name}-${stdenv.hostPlatform.parsed.cpu.name}'
    ninjaCheckPhase
  '';

  installPhase = ''
    mkdir -p $out

    # Extract the generated tarball into the store
    tar xf $INSTALLABLE_PACKAGE -C $out --strip-components=3 ''${out/#\/}
    find $out -type d -empty -delete

    # fix installation weirdness, also present in Apple’s official tarballs
    mv $out/local/include/indexstore $out/include
    rmdir $out/local/include $out/local
    rm -r $out/bin/sdk-module-lists $out/bin/swift-api-checker.py

    wrapProgram $out/bin/swift \
      --suffix C_INCLUDE_PATH : $out/lib/swift/clang/include \
      --suffix CPLUS_INCLUDE_PATH : $out/lib/swift/clang/include \
      --suffix LIBRARY_PATH : ${icu}/lib:${libuuid.out}/lib
  '';

  # Hack to avoid build and install directories in RPATHs.
  preFixup = "rm -rf $SWIFT_BUILD_ROOT $SWIFT_INSTALL_DIR";

  meta = with lib; {
    description = "The Swift Programming Language";
    homepage = "https://github.com/apple/swift";
    maintainers = with maintainers; [ dtzWill ];
    license = licenses.asl20;
    # Swift doesn't support 32bit Linux, unknown on other platforms.
    platforms = platforms.linux;
    badPlatforms = platforms.i686;
  };
}
