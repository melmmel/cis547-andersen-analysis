int g_safe = 10;
int *g_ptr = &g_safe;

void child(void) {
    int local_val = 42;
    g_ptr = &local_val;
    *g_ptr += 1;        /* Safe: local_val is still on the stack */
    g_ptr = &g_safe;    /* Strong update before frame teardown */
}

int main(void) {
    child();
    return *g_ptr;      /* Safe: dereferences g_safe, never local_val */
}