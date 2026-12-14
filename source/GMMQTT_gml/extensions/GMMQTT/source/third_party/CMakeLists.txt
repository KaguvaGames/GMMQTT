cmake_minimum_required(VERSION 3.18)

# =============================================================================
# third_party: Mbed TLS (TLS 1.2 / 1.3, X.509, SHA-1 and base64 for the WebSocket hand-shake), vendored.
#
#  - vendor/mbedtls holds include/, library/, 3rdparty/ and LICENSE of Mbed TLS 3.6.8 (the 3.6 LTS branch),
#    https://github.com/Mbed-TLS/mbedtls (Apache-2.0 OR GPL-2.0-or-later; used under Apache-2.0). To update: copy those
#    folders of a newer 3.6.x release over it and change MBEDTLS_VERSION below.
#  - Our settings are in config/gmmqtt_mbedtls_config.h (MBEDTLS_USER_CONFIG_FILE): thread-safe PSA crypto, because
#    every client has its own network thread; no server, DTLS or file key storage.
#  - Built as an OBJECT library whose objects go straight into our library (EXT_MAIN_TARGET): the shared library on
#    desktop / Android. On iOS the sources are added to the extension itself (a separate static library would be left
#    out of the xcframework's .a). Nothing to ship next to ours.
#  - Another Mbed TLS 3.6 checkout can be used with -DEXT_TP_MBEDTLS_ROOT=<folder>.
# =============================================================================

enable_language(C)
add_library(ext_third_party INTERFACE)

set(MBEDTLS_VERSION "3.6.8")
set(EXT_TP_MBEDTLS_ROOT "${CMAKE_CURRENT_LIST_DIR}/vendor/mbedtls" CACHE PATH "Mbed TLS 3.6 source folder")
message(STATUS "[third_party] Mbed TLS ${MBEDTLS_VERSION}: ${EXT_TP_MBEDTLS_ROOT}")

if(NOT EXISTS "${EXT_TP_MBEDTLS_ROOT}/include/mbedtls/ssl.h" OR NOT EXISTS "${EXT_TP_MBEDTLS_ROOT}/library/ssl_tls.c")
  message(FATAL_ERROR "[third_party] Mbed TLS sources not found. Searched: ${EXT_TP_MBEDTLS_ROOT}/include/mbedtls/ssl.h, "
                      "${EXT_TP_MBEDTLS_ROOT}/library/ssl_tls.c. Set EXT_TP_MBEDTLS_ROOT to a Mbed TLS 3.6 source folder.")
endif()
if(NOT EXT_MAIN_TARGET)
  message(FATAL_ERROR "[third_party] EXT_MAIN_TARGET is not set (include this folder from the generated CMakeLists.txt)")
endif()

file(GLOB _MBEDTLS_SRC CONFIGURE_DEPENDS "${EXT_TP_MBEDTLS_ROOT}/library/*.c")
set(_MBEDTLS_INC "${EXT_TP_MBEDTLS_ROOT}/include" "${EXT_TP_MBEDTLS_ROOT}/library" "${CMAKE_CURRENT_LIST_DIR}/config")
set(_MBEDTLS_DEF "MBEDTLS_USER_CONFIG_FILE=\"gmmqtt_mbedtls_config.h\"")

if(EXTGEN_IS_APPLE_MOBILE OR CMAKE_OSX_SYSROOT MATCHES "iphone|appletv")
  target_sources(${EXT_MAIN_TARGET} PRIVATE ${_MBEDTLS_SRC})
  set_source_files_properties(${_MBEDTLS_SRC} DIRECTORY "${CMAKE_SOURCE_DIR}" PROPERTIES COMPILE_OPTIONS "-w")
  target_include_directories(${EXT_MAIN_TARGET} PRIVATE "${EXT_TP_MBEDTLS_ROOT}/library")
else()
  add_library(tp_mbedtls OBJECT ${_MBEDTLS_SRC})
  set_target_properties(tp_mbedtls PROPERTIES POSITION_INDEPENDENT_CODE ON C_STANDARD 99 C_VISIBILITY_PRESET hidden)
  target_include_directories(tp_mbedtls PRIVATE ${_MBEDTLS_INC})
  target_compile_definitions(tp_mbedtls PRIVATE ${_MBEDTLS_DEF})
  if(MSVC)
    target_compile_definitions(tp_mbedtls PRIVATE _CRT_SECURE_NO_WARNINGS WIN32_LEAN_AND_MEAN)
    target_compile_options(tp_mbedtls PRIVATE /W1)  # third-party code: keep its warnings out of our /W4 build
  else()
    target_compile_options(tp_mbedtls PRIVATE -w)
  endif()
  target_sources(${EXT_MAIN_TARGET} PRIVATE $<TARGET_OBJECTS:tp_mbedtls>)
endif()

# Usage requirements of our sources: the headers and the same configuration
target_include_directories(ext_third_party SYSTEM INTERFACE "${EXT_TP_MBEDTLS_ROOT}/include" "${CMAKE_CURRENT_LIST_DIR}/config")
target_compile_definitions(ext_third_party INTERFACE ${_MBEDTLS_DEF})

if(WIN32)
  target_link_libraries(ext_third_party INTERFACE ws2_32 bcrypt crypt32)
elseif(APPLE)
  target_link_libraries(ext_third_party INTERFACE "-framework Security" "-framework CoreFoundation")
elseif(ANDROID)
  target_link_libraries(ext_third_party INTERFACE log)
elseif(UNIX)
  find_package(Threads REQUIRED)
  target_link_libraries(ext_third_party INTERFACE Threads::Threads)
endif()

set(EXT_TP_RUNTIME_DLLS "" PARENT_SCOPE)
