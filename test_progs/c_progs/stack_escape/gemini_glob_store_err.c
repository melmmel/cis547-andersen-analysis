void *malloc(__SIZE_TYPE__ size);
void free(void *ptr);

struct Box {
    int *ptr;
};

void child(struct Box *b) {
    int local_val = 99;
    b->ptr = &local_val;
}

void parent(struct Box *b) {
    child(b);
}

int main(void) {
    struct Box *box = (struct Box *)malloc(sizeof(struct Box));
    if (!box) {
        return 1;
    }
    parent(box);
    int val = *(box->ptr); /* Dereferences StackAllocPoint("child", "local_val") */
    free(box);
    return val;
}