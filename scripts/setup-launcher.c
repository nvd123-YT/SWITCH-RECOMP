/*
 * Native RecompLauncher setup entry point.
 *
 * The launcher requires prepare.program to name a real file in the install
 * folder. This helper locates setup.py beside itself, then starts Python 3.
 * Keeping the script lookup relative to the helper supports both a portable
 * release folder (tools/setup-launcher) and an imported macOS app
 * (Contents/MacOS/tools/setup-launcher).
 */
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#include <io.h>
#include <process.h>
#include <wchar.h>

static wchar_t *sibling_setup(const wchar_t *executable) {
    const wchar_t *back = wcsrchr(executable, L'\\');
    const wchar_t *forward = wcsrchr(executable, L'/');
    const wchar_t *slash = back;
    if (!slash || (forward && forward > slash)) slash = forward;

    size_t prefix = slash ? (size_t)(slash - executable + 1) : 0;
    const size_t script_len = sizeof(L"setup.py") / sizeof(wchar_t);
    wchar_t *script = (wchar_t *)calloc(prefix + script_len, sizeof(wchar_t));
    if (!script) return NULL;
    if (prefix) wmemcpy(script, executable, prefix);
    wmemcpy(script + prefix, L"setup.py", script_len);
    return script;
}

int wmain(int argc, wchar_t **argv) {
    if (argc < 1 || !argv || !argv[0]) {
        fwprintf(stderr, L"Could not determine the setup helper location.\n");
        return 2;
    }

    wchar_t *script = sibling_setup(argv[0]);
    if (!script) {
        fwprintf(stderr, L"Could not allocate the setup script path.\n");
        return 127;
    }
    if (_waccess(script, 4) != 0) {
        fwprintf(stderr, L"Setup script is missing beside the setup helper: %ls\n", script);
        free(script);
        return 2;
    }

    wchar_t **child = (wchar_t **)calloc((size_t)argc + 3, sizeof(*child));
    if (!child) {
        free(script);
        fwprintf(stderr, L"Could not allocate setup arguments.\n");
        return 127;
    }

    child[0] = L"py";
    child[1] = L"-3";
    child[2] = script;
    for (int i = 1; i < argc; ++i) child[i + 2] = argv[i];

    errno = 0;
    intptr_t status = _wspawnvp(_P_WAIT, L"py", (const wchar_t * const *)child);

    /* Some Python installations provide python.exe but not the py.exe launcher. */
    if (status == -1 && errno == ENOENT) {
        child[0] = L"python";
        child[1] = script;
        for (int i = 1; i < argc; ++i) child[i + 1] = argv[i];
        child[argc + 1] = NULL;
        errno = 0;
        status = _wspawnvp(_P_WAIT, L"python", (const wchar_t * const *)child);
    }

    free(child);
    free(script);
    if (status == -1) {
        fwprintf(stderr,
                 L"Python 3 was not found. Install Python 3 and enable the Python launcher or add python.exe to PATH.\n");
        return 127;
    }
    return (int)status;
}

#else
#include <unistd.h>

static char *sibling_setup(const char *executable) {
    const char *slash = strrchr(executable, '/');
    size_t prefix = slash ? (size_t)(slash - executable + 1) : 0;
    const size_t script_len = sizeof("setup.py");
    char *script = (char *)calloc(prefix + script_len, 1);
    if (!script) return NULL;
    if (prefix) memcpy(script, executable, prefix);
    memcpy(script + prefix, "setup.py", script_len);
    return script;
}

int main(int argc, char **argv) {
    if (argc < 1 || !argv || !argv[0]) {
        fputs("Could not determine the setup helper location.\n", stderr);
        return 2;
    }

    char *script = sibling_setup(argv[0]);
    if (!script) {
        fputs("Could not allocate the setup script path.\n", stderr);
        return 127;
    }
    if (access(script, R_OK) != 0) {
        fprintf(stderr, "Setup script is missing beside the setup helper: %s\n", script);
        free(script);
        return 2;
    }

    char **child = (char **)calloc((size_t)argc + 2, sizeof(*child));
    if (!child) {
        free(script);
        fputs("Could not allocate setup arguments.\n", stderr);
        return 127;
    }

    child[0] = "python3";
    child[1] = script;
    for (int i = 1; i < argc; ++i) child[i + 1] = argv[i];
    child[argc + 1] = NULL;

    execvp("python3", child);
    int saved_errno = errno;
    free(child);
    free(script);

    if (saved_errno == ENOENT) {
        fputs("Python 3 was not found. Install Python 3 and make python3 available on PATH.\n", stderr);
    } else {
        errno = saved_errno;
        perror("Could not start Python 3");
    }
    return 127;
}
#endif
