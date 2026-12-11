#include "ab_diagnosis.h"
#include "ab_session.h"
#include <stdio.h>
const char* AB_Handshake_Explain(const AB_Handshake* seen, int* code, char* line, size_t size) {
    char tls[32] = "no TLS error";
    if (seen->tls_error) snprintf(tls, sizeof(tls), "TLS error %d", seen->tls_code);
    snprintf(line, size, "Handshake failed: %u packets from band, %s, %s", seen->packets,
             seen->link_opened ? "link opened" : "link not opened", tls);
    *code = seen->tls_error ? AB_ERR_TLS : AB_ERR_TIMEOUT;
    if (seen->tls_error) return "Secure session with the band failed";
    if (seen->link_opened) return "Link opened but the secure session did not start";
    if (seen->packets) return "Band answered but the link did not open";
    return "Band did not answer";
}
