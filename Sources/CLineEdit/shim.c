#include <locale.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <langinfo.h>
#include <readline/readline.h>

#include "CLineEdit.h"

static le_completer user_completer;
static char **matches;
static int match_count;

static char *next_match(const char *text, int state) {
    static int index;
    if (state == 0) {
        index = 0;
        matches = user_completer(text, &match_count);
    }
    if (index < match_count) return matches[index++]; /* libedit frees it */
    free(matches);
    matches = NULL;
    match_count = 0;
    return NULL;
}

static char **complete(const char *text, int start, int end) {
    (void)start;
    (void)end;
    rl_attempted_completion_over = 1; /* never fall back to file names */
    return rl_completion_matches(text, next_match);
}

void le_init(le_completer completer) {
    /* Multi-byte input (Chinese, Japanese) needs a UTF-8 character type. */
    setlocale(LC_CTYPE, "");
    if (strcmp(nl_langinfo(CODESET), "UTF-8") != 0) setlocale(LC_CTYPE, "en_US.UTF-8");
    user_completer = completer;
    rl_readline_name = "jtdict";
    rl_initialize();
    rl_attempted_completion_function = complete;
}

char *le_readline(const char *prompt) { return readline(prompt); }

void le_add_history(const char *line) { add_history(line); }

/* popen keeps `less` in our process group, so it can read the keyboard.
   (Foundation's Process would start it in the background, where it stops.) */
int le_page(const char *text) {
    FILE *pipe = popen("LESSCHARSET=utf-8 /usr/bin/less -R", "w");
    if (pipe == NULL) return -1;
    fputs(text, pipe); /* quitting early is fine: SIGPIPE is ignored */
    return pclose(pipe) == 0 ? 0 : -1;
}
