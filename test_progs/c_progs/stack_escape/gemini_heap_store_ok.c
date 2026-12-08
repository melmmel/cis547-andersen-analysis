void *malloc(__SIZE_TYPE__ size);
void free(void *ptr);

int g_safe = 25;

struct Pair {
    int *child_scratch;
    int *parent_data;
};

void child(struct Pair *p) {
    int local_tmp = 99;
    p->child_scratch = &local_tmp;
    *(p->child_scratch) += 1;   /* Safe: dereferenced inside child */
}

int main(void) {
    struct Pair *pair = (struct Pair *)malloc(sizeof(struct Pair));
    if (!pair) {
        return 1;
    }
    pair->child_scratch = (int *)0;
    pair->parent_data = &g_safe;

    child(pair);

    int res = *(pair->parent_data); /* Safe: reads g_safe via parent_data */
    free(pair);
    return res;
}