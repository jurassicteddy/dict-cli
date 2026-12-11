#ifndef CLINEEDIT_H
#define CLINEEDIT_H

/* Returns a malloc'd array of malloc'd strings and stores its length in count. */
typedef char **(*le_completer)(const char *prefix, int *count);

void le_init(le_completer completer);
/* Returns a malloc'd line, or NULL at end of input. */
char *le_readline(const char *prompt);
void le_add_history(const char *line);
/* Shows text in `less`. Returns 0 on success. */
int le_page(const char *text);

#endif
