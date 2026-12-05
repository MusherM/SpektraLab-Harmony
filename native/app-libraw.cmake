# The app's RAW stack is built here instead of through the pinned engine's
# cmake/LibRaw.cmake: that file only accepts LibRaw 0.22.2, which rejects Nikon
# HE/HE* NEF. scripts/setup-libraw.sh fetches and verifies the pinned
# HE-capable tree; SPEKTRALAB_LIBRAW_SOURCE points at it.
set(SPEKTRALAB_LIBRAW_SOURCE "" CACHE PATH "Verified LibRaw source tree with the Nikon HE/HE* decoder")
if(NOT EXISTS "${SPEKTRALAB_LIBRAW_SOURCE}/libraw/libraw.h")
    message(FATAL_ERROR "Run scripts/setup-libraw.sh and set SPEKTRALAB_LIBRAW_SOURCE")
endif()
if(NOT EXISTS "${SPEKTRALAB_LIBRAW_SOURCE}/src/decoders/nikonhe.cpp")
    message(FATAL_ERROR "LibRaw at ${SPEKTRALAB_LIBRAW_SOURCE} has no Nikon HE/HE* decoder (src/decoders/nikonhe.cpp)")
endif()
file(GLOB_RECURSE libraw_sources CONFIGURE_DEPENDS "${SPEKTRALAB_LIBRAW_SOURCE}/src/*.cpp")
# *_ph.cpp are replacement placeholders for LibRaw's no-postprocessing build,
# not extra implementations.
list(FILTER libraw_sources EXCLUDE REGEX "/[^/]*_ph\\.cpp$")
add_library(spk_libraw STATIC ${libraw_sources})
target_include_directories(spk_libraw PUBLIC "${SPEKTRALAB_LIBRAW_SOURCE}")
target_compile_definitions(spk_libraw PUBLIC LIBRAW_NODLL)
# Keep per-instance decoder state and bounded parallel processing.
option(SPEKTRALAB_LIBRAW_OPENMP "Enable bounded parallel LibRaw processing" ON)
if(SPEKTRALAB_LIBRAW_OPENMP)
    find_package(OpenMP REQUIRED COMPONENTS CXX)
    target_link_libraries(spk_libraw PUBLIC OpenMP::OpenMP_CXX)
    target_compile_definitions(spk_libraw PUBLIC SPEKTRALAB_RAW_OPENMP=1)
else()
    target_compile_definitions(spk_libraw PUBLIC SPEKTRALAB_RAW_OPENMP=0)
endif()
target_compile_features(spk_libraw PUBLIC cxx_std_11)
set_target_properties(spk_libraw PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_link_libraries(spk_libraw PUBLIC m)
# LibRaw's own sources are not ours to warn about.
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(spk_libraw PRIVATE -w)
endif()
# Select the LGPL-2.1 option offered by the LibRaw dual license.
file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/third-party/LibRaw")
foreach(notice LICENSE.LGPL COPYRIGHT)
    configure_file("${SPEKTRALAB_LIBRAW_SOURCE}/${notice}" "third-party/LibRaw/${notice}" COPYONLY)
endforeach()
