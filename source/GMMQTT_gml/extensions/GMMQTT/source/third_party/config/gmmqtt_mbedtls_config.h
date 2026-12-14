// GMMQTT's changes to Mbed TLS's default configuration (mbedtls/mbedtls_config.h), read through
// MBEDTLS_USER_CONFIG_FILE by Mbed TLS and by GMMQTT's own sources.
#pragma once

// Every MQTT client runs on its own thread, and PSA crypto (used by TLS 1.3) has global state: make it thread-safe.
#define MBEDTLS_THREADING_C
#if defined(_WIN32)
    // Windows has no pthreads: GMMQTT installs SRW-lock mutexes with mbedtls_threading_set_alt (threading_alt.h)
    #define MBEDTLS_THREADING_ALT
#else
    #define MBEDTLS_THREADING_PTHREAD
#endif

// Not used by an MQTT client, and smaller without them
#undef MBEDTLS_SSL_SRV_C
#undef MBEDTLS_SSL_CACHE_C
#undef MBEDTLS_SSL_TICKET_C
#undef MBEDTLS_SSL_COOKIE_C
#undef MBEDTLS_SSL_DTLS_HELLO_VERIFY
#undef MBEDTLS_SSL_DTLS_ANTI_REPLAY
#undef MBEDTLS_SSL_DTLS_CLIENT_PORT_REUSE
#undef MBEDTLS_SSL_DTLS_CONNECTION_ID
#undef MBEDTLS_SSL_PROTO_DTLS
#undef MBEDTLS_NET_C
#undef MBEDTLS_PSA_ITS_FILE_C
#undef MBEDTLS_PSA_CRYPTO_STORAGE_C
#undef MBEDTLS_DEBUG_C
