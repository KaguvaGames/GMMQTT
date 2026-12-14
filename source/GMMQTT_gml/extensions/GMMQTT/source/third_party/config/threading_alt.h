// Mbed TLS mutex type for MBEDTLS_THREADING_ALT (Windows only, see gmmqtt_mbedtls_config.h). The functions are
// installed by GMMQTT (mbedtls_threading_set_alt) before any TLS is used.
#pragma once

typedef struct mbedtls_threading_mutex_t
{
    void* lock;      // SRWLOCK (one pointer), kept opaque so this header needs no <windows.h>
    char is_valid;
} mbedtls_threading_mutex_t;
