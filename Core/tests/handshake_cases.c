/* Included by loopback_test.c: handshakes that never complete, and what the
 * core tells the user and the log about each one. */
typedef enum { BAND_SILENT, BAND_JUNK, BAND_NO_TLS } HandshakeCase;

static void run_handshake_case(const char* executable, const char* name, HandshakeCase kind,
                               size_t packet_size, const char* message, const char* line) {
    fprintf(stderr, "CASE %s (%zu-byte transport)\n", name, packet_size);
    int transport[2], control[2] = {-1, -1};
    pid_t child = 0;
    if (kind == BAND_NO_TLS) {
        BandConfig config = {.intensity = 3, .packet_size = packet_size, .mute_tls = true};
        child = spawn_band(executable, config, transport, control);
    } else {
        /* No band process: nothing ever reads the far end of the transport. */
        assert(socketpair(AF_UNIX, SOCK_DGRAM, 0, transport) == 0);
    }
    TestContext context = {.mutex = PTHREAD_MUTEX_INITIALIZER,
        .transport = transport[0], .packet_size = packet_size};
    AB_Session* session = AB_Session_Create(test_send, test_done, test_log, &context, packet_size);
    assert(session);
    /* Two 300 ms handshake attempts, then a 500 ms handoff nobody answers. */
    AB_Session_SetTimeouts(session, 22000, 500, 3000, 300);
    double start = now_seconds();
    assert(AB_Session_Start(session, AB_OP_PULSE) == AB_OK);
    for (;;) {
        pthread_mutex_lock(&context.mutex);
        bool done = context.done_count != 0;
        pthread_mutex_unlock(&context.mutex);
        if (done) break;
        assert(now_seconds() - start < 3);
        struct pollfd descriptor = {transport[0], POLLIN, 0};
        assert(poll(&descriptor, 1, 10) >= 0);
        uint8_t packet[65536];
        ssize_t size;
        while ((size = recv(transport[0], packet, sizeof(packet), MSG_DONTWAIT)) > 0) {
            AB_Session_Receive(session, packet, (size_t)size);
        }
        if (kind == BAND_JUNK) {
            /* A data packet for a session that was never opened. */
            const uint8_t junk[] = {0x00, 0x2a};
            AB_Session_Receive(session, junk, sizeof(junk));
        }
    }
    assert(AB_Session_IsMuted(session));
    AB_Session_Destroy(session);
    fprintf(stderr, "result=%d message=%s\n", context.result, context.message);
    assert(context.done_count == 1 && context.sent > 0);
    assert(context.result == AB_ERR_TIMEOUT);
    assert(!strcmp(context.message, message));
    assert(strstr(context.diagnosis, "Handshake failed: ") && strstr(context.diagnosis, line));
    /* Both attempts ran before the handoff, and the pulse was never written. */
    assert(context.handoff_time - start >= 0.55 && context.done_time - start < 2);
    assert(context.intensity == 0);
    if (child) {
        assert(send(control[0], "X", 1, 0) == 1);
        int status;
        assert(waitpid(child, &status, 0) == child);
        assert(WIFEXITED(status) && WEXITSTATUS(status) == 0);
        BandEvent event;
        while (recv(control[0], &event, sizeof(event), MSG_DONTWAIT) == sizeof(event)) {
            assert(event.type != 'S' && event.type != 'P' && event.type != 'A');
        }
        close(control[0]);
    } else {
        close(transport[1]);
    }
    close(transport[0]);
    pthread_mutex_destroy(&context.mutex);
    fprintf(stderr, "PASS %s\n", name);
}

static void run_handshake_cases(const char* executable, size_t packet_size) {
    run_handshake_case(executable, "silent band", BAND_SILENT, packet_size,
        "Band did not answer", "0 packets from band, link not opened, no TLS error");
    run_handshake_case(executable, "junk from band", BAND_JUNK, packet_size,
        "Band answered but the link did not open", "link not opened, no TLS error");
    run_handshake_case(executable, "link opens without TLS", BAND_NO_TLS, packet_size,
        "Link opened but the secure session did not start", "link opened, no TLS error");
}
