include(ExternalProject)

# ngspice 44's bison grammar needs bison >= 3; macOS only ships bison 2.3, so a
# Homebrew bison is required.  Detect it instead of hard-coding the Intel path:
# on Apple Silicon Homebrew lives in /opt/homebrew, on Intel in /usr/local.
set( KMB_BISON_PREFIX "" )
foreach( _bison_prefix /opt/homebrew/opt/bison /usr/local/opt/bison )
    if( EXISTS "${_bison_prefix}/bin/bison" )
        set( KMB_BISON_PREFIX "${_bison_prefix}" )
        break()
    endif()
endforeach()

if( KMB_BISON_PREFIX STREQUAL "" )
    message( FATAL_ERROR
             "ngspice needs bison >= 3 (macOS ships 2.3).  Install it with 'brew install bison'." )
endif()

message( STATUS "ngspice: using bison from ${KMB_BISON_PREFIX}" )

ExternalProject_Add(
    ngspice
    PREFIX  ngspice
    GIT_REPOSITORY git://git.code.sf.net/p/ngspice/ngspice
    GIT_TAG ngspice-44.2
    UPDATE_COMMAND      ""
    PATCH_COMMAND       ""
    # YACC is passed explicitly: without it configure picks the system bison
    # 2.3 and the build dies on parse-bison.y.
    CONFIGURE_COMMAND ${CMAKE_COMMAND} -E env
        "PATH=${KMB_BISON_PREFIX}/bin:$ENV{PATH}"
        "YACC=${KMB_BISON_PREFIX}/bin/bison"
        ./autogen.sh
    COMMAND ${CMAKE_COMMAND} -E env
        "PATH=${KMB_BISON_PREFIX}/bin:$ENV{PATH}"
        "YACC=${KMB_BISON_PREFIX}/bin/bison"
        ./configure --prefix=${ngspice_INSTALL_DIR} --with-ngshared
        --enable-xspice --enable-cider --disable-debug --disable-openmp
        LDFLAGS=-L${KMB_BISON_PREFIX}/lib
    # build-ngspice.sh pre-generates the bison parser header, then runs make.
    # Needed because bison >= 3 leaves parse-bison.tab.h while ngspice includes
    # parse-bison.h (see the script's header comment).
    BUILD_COMMAND  ${BIN_DIR}/build-ngspice.sh ${CMAKE_MAKE_PROGRAM} ${KMB_BISON_PREFIX}/bin
    BUILD_IN_SOURCE 1
    INSTALL_COMMAND make install
)