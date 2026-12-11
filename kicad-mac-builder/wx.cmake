include(ExternalProject)

if (NOT DEFINED KICAD_CMAKE_BUILD_TYPE )
    message( FATAL_ERROR "KICAD_CMAKE_BUILD_TYPE must be set.  Please see the README or try build.py." )
elseif ( KICAD_CMAKE_BUILD_TYPE STREQUAL "Release" )
    set(wxwidgets_MAKE_ARGS "BUILD=debug")
else ( ) # assume debug
    set(wxwidgets_MAKE_ARGS "BUILD=debug")
endif()


ExternalProject_Add(
    wxwidgets
    PREFIX  wxwidgets
    GIT_REPOSITORY https://gitlab.com/kicad/code/wxWidgets.git
    GIT_TAG kicad/macos-wx-3.2
    CONFIGURE_COMMAND   CPPFLAGS=-D__ASSERT_MACROS_DEFINE_VERSIONS_WITHOUT_UNDERSCORES=1 MAC_OS_X_VERSION_MIN_REQUIRED=${MACOS_MIN_VERSION} CC=clang CXX=clang++ ./configure
                        --prefix=${wxwidgets_INSTALL_DIR}
                        --with-macosx-version-min=${MACOS_MIN_VERSION}
                        --enable-unicode
                        --with-osx_cocoa
                        --enable-sound
                        --enable-graphics_ctx
                        --enable-display
                        --enable-geometry
                        --enable-debug_flag
                        --enable-debug
                        --enable-optimise
                        --disable-debugreport
                        --enable-uiactionsim
                        --enable-autoidman
                        --enable-monolithic
                        --enable-aui
                        --enable-html
                        --disable-stl
                        --enable-richtext
                        --disable-mediactrl
                        --with-libjpeg=builtin
                        --with-libpng=builtin
                        --with-regex=builtin
                        --with-libtiff=builtin
                        --with-zlib=builtin
                        --with-expat=builtin
                        --without-liblzma
                        --with-opengl
    UPDATE_COMMAND ""
    BUILD_COMMAND make ${wxwidgets_MAKE_ARGS}
    BUILD_IN_SOURCE 1
 )

ExternalProject_Get_Property(wxwidgets SOURCE_DIR)
set( wxwidgets_SOURCE_DIR ${SOURCE_DIR})

ExternalProject_Add(
    wxpython
    DEPENDS python wxwidgets
    BUILD_IN_SOURCE     1
    GIT_REPOSITORY https://github.com/wxWidgets/Phoenix.git
    GIT_TAG 78938da1218483024b3a7acf55b5fb5513882916
    UPDATE_COMMAND      ""
    PATCH_COMMAND       /usr/bin/python3 ${BIN_DIR}/patch-wxpython.py <SOURCE_DIR>
    CONFIGURE_COMMAND   ""
    BUILD_COMMAND WXWIN=${wxwidgets_SOURCE_DIR} MAC_OS_X_VERSION_MIN_REQUIRED=${MACOS_MIN_VERSION} ${PYTHON_INSTALL_DIR}/Python.framework/Versions/Current/bin/python3 build.py --use_syswx --prefix=${wxwidgets_INSTALL_DIR} touch etg --nodoc sip build_py
    INSTALL_COMMAND MAC_OS_X_VERSION_MIN_REQUIRED=${MACOS_MIN_VERSION} ${PYTHON_INSTALL_DIR}/Python.framework/Versions/Current/bin/python3 build.py install_py --nodoc --prefix=${wxwidgets_INSTALL_DIR}
    COMMAND rm -f ${PYTHON_INSTALL_DIR}/Python.framework/Versions/Current/lib/site-packages/wx/libwx*.dylib # TODO: see if this is still needed
)

# wxPython's `etg` step parses doxygen XML generated from the wxWidgets sources
# (it produces sip/gen/*.sip, which are not checked in).  Upstream downloads a
# pinned doxygen 1.8.8 from wxpython.org, which no longer resolves; use a
# locally installed doxygen instead so the build works offline.
option( KMB_WXPYTHON_DOCS "Generate wxPython etg input (needs doxygen)" ON )

if( KMB_WXPYTHON_DOCS )
find_program( KMB_DOXYGEN_EXECUTABLE doxygen HINTS /opt/homebrew/bin /usr/local/bin )
if( NOT KMB_DOXYGEN_EXECUTABLE )
    message( FATAL_ERROR "wxPython needs doxygen to generate its sip files.  Install it with 'brew install doxygen'." )
endif()
message( STATUS "wxpython: using doxygen from ${KMB_DOXYGEN_EXECUTABLE}" )

ExternalProject_Add_Step(
    wxpython
    download_dox
    COMMENT "Linking local doxygen for wxpython"
    DEPENDEES configure
    WORKING_DIRECTORY <SOURCE_DIR>
    COMMAND ${CMAKE_COMMAND} -E make_directory <SOURCE_DIR>/bin
    COMMAND ${CMAKE_COMMAND} -E create_symlink ${KMB_DOXYGEN_EXECUTABLE} <SOURCE_DIR>/bin/doxygen
)

ExternalProject_Add_Step(
    wxpython
    prep_dox
    COMMENT "Generating wxwidgets XML with doxygen"
    DEPENDEES download_dox
    DEPENDERS build
    WORKING_DIRECTORY ${wxwidgets_SOURCE_DIR}/docs/doxygen
    COMMAND WX_SKIP_DOXYGEN_VERSION_CHECK=1 DOXYGEN=<SOURCE_DIR>/bin/doxygen ./regen.sh xml
)
endif()

# wxPython's own build.py wants bin/waf-<ver> and fetches it from wxpython.org,
# which no longer serves it.  Keep a local copy so the build works offline.
ExternalProject_Add_Step(
    wxpython
    ensure_waf
    COMMENT "Ensuring local waf for wxPython"
    DEPENDEES patch
    DEPENDERS configure
    COMMAND ${BIN_DIR}/fetch-waf.sh <SOURCE_DIR>
)
