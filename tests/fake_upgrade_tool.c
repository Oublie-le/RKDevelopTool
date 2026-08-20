#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static volatile sig_atomic_t g_cancelled = 0;

static void handle_interrupt(int signal_number) {
    (void)signal_number;
    g_cancelled = 1;
}

static void write_all(const void *bytes, size_t length) {
    const uint8_t *cursor = bytes;
    while (length > 0) {
        ssize_t written = write(STDOUT_FILENO, cursor, length);
        if (written > 0) {
            cursor += (size_t)written;
            length -= (size_t)written;
            continue;
        }
        if (written < 0 && errno == EINTR) continue;
        _exit(70);
    }
}

static void write_text(const char *text) {
    write_all(text, strlen(text));
}

int main(int argc, char **argv) {
    if (argc != 2) return 64;
    const char *scenario = argv[1];

    if (strcmp(scenario, "tail-order") == 0) {
        write_text("first line\n");
        write_text("last line without newline");
        return 0;
    }

    if (strcmp(scenario, "large-output") == 0) {
        write_text("large begin\n");
        char block[8192];
        memset(block, 'x', sizeof(block));
        for (int index = 0; index < 512; index++) write_all(block, sizeof(block));
        write_text("\nlarge tail without newline");
        return 0;
    }

    if (strcmp(scenario, "intermediate-success") == 0) {
        write_text("Download Boot Success\nDownload Firmware Success\n");
        return 0;
    }

    if (strcmp(scenario, "terminal-success") == 0) {
        write_text("Download Firmware Success\nUpgrade firmware ok.\n");
        return 0;
    }

    if (strcmp(scenario, "cancel-exits-zero") == 0) {
        signal(SIGINT, handle_interrupt);
        write_text("Download Firmware Success\n");
        while (!g_cancelled) usleep(1000);
        /* Deliberately misleading: cancellation must outrank status and text. */
        write_text("Upgrade firmware ok.\n");
        return 0;
    }

    return 65;
}
