#ifndef AB_DIAGNOSIS_H
#define AB_DIAGNOSIS_H
#include <stdbool.h>
#include <stddef.h>
/* What the band did while a handshake failed, summed over every attempt. */
typedef struct {
    unsigned packets;  /* packets received from the band */
    bool link_opened;  /* the Gattlink session reached ready */
    bool tls_error;    /* the DTLS handshake ended in an error */
    int tls_code;      /* the last DTLS error, 0 when none */
} AB_Handshake;
/* Picks the result code and the message for the user, and writes one log
 * line with the numbers into line. The message is a static string. */
const char* AB_Handshake_Explain(const AB_Handshake* seen, int* code, char* line, size_t size);
#endif
