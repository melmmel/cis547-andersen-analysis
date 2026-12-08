int g_safe = 77;

int *identity(int *ptr) {
    return ptr;
}

void child(void) {
    int local_var = 12;
    int *p = identity(&local_var);
    *p += 5;            /* Safe: local_var is still live in child */
}

int main(void) {
    child();
    int *safe_p = identity(&g_safe);
    return *safe_p;     /* Safe: safe_p points only to g_safe */
}