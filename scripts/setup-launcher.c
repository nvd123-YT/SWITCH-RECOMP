/*
 * RecompLauncher setup entry point.
 *
 * RecompLauncher requires prepare.program to name a real file in the installed
 * game folder. This tiny native launcher keeps Python as a normal prerequisite
 * while making the setup program discoverable on Windows, macOS and Linux.
 */
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <stdint.h>

#ifdef _WIN32
#include <wchar.h>
#include <process.h>

int wmain(int argc, wchar_t **argv) {
    if (argc < 2) {
        fwprintf(stderr, L"No setup script was supplied.\n");
        return 2;
    }

    /* Prefer the Python launcher, which explicitly selects Python 3. */
    wchar_t **child = (wchar_t **)calloc((size_t)argc + 2, sizeof(*child));
    if (!child) {
        fwprintf(stderr, L"Could not allocate setup arguments.\n");
        return 127;
    }

    child[0] = L"py";
    child[1] = L"-3";
    for (int i = 1; i < argc; ++i) {
        child[i + 1] = argv[i];
    }
    child[argc + 1] = NULL;

    errno = 0;
    intptr_t status = _wspawnvp(_P_WAIT, L"py", (const wchar_t * const *)child);

    /* Some Python installations provide python.exe but not the py.exe launcher. */
    if (status == -1 && errno == ENOENT) {
        child[0] = L"python";
        for (int i = 1; i < argc; ++i) {
            child[i] = argv[i];
        }
        child[argc] = NULL;
        errno = 0;
        status = _wspawnvp(_P_WAIT, L"python", (const wchar_t * const *)child);
    }

    free(child);
    if (status == -1) {
        fwprintf(stderr,
                 L"Python 3 was not found. Install Python 3 and enable the Python launcher or add python.exe to PATH.\n");
        return 127;
    }
    return (int)status;
}

#else
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc < 2) {
        fputs("No setup script was supplied.\n", stderr);
        return 2;
    }

    char **child = (char **)calloc((size_t)argc + 1, sizeof(*child));
    if (!child) {
        fputs("Could not allocate setup arguments.\n", stderr);
        return 127;
    }

    child[0] = "python3";
    for (int i = 1; i < argc; ++i) {
        child[i] = argv[i];
    }
    child[argc] = NULL;

    execvp("python3", child);
    int saved_errno = errno;
    free(child);

    if (saved_errno == ENOENT) {
        fputs("Python 3 was not found. Install Python 3 and make python3 available on PATH.\n", stderr);
    } else {
        errno = saved_errno;
        perror("Could not start Python 3");
    }
    return 127;
}
#endif
