int *create_dangling(void) {
    int secret = 42;
    return &secret;
}

int parent(void) {
    int *ptr = create_dangling();
    return *ptr; /* Dereferences StackAllocPoint("create_dangling", "secret") */
}

int main(void) {
    return parent();
}