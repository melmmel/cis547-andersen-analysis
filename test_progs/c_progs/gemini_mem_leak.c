void *malloc(__SIZE_TYPE__ size);
void free(void *ptr);

struct Node {
    int *payload;
    int tag;
};

struct Cache {
    int *data;
    int size;
};

typedef void (*alloc_cb_t)(void **out);

/* Uninitialized tentative global (avoids Constant::Null in global initializers) */
struct Cache *g_cache;

/* Freed Site #1: returned from helper and freed in main */
int *alloc_array(int count) {
    int *arr = (int *)malloc((__SIZE_TYPE__)count * sizeof(int));
    if (arr) {
        arr[0] = 42;
    }
    return arr;
}

/* Freed Sites #2 (struct) and #3 (nested field): freed via destroy_node */
struct Node *alloc_node(int val) {
    struct Node *n = (struct Node *)malloc(sizeof(struct Node));
    if (!n) {
        return (struct Node *)0;
    }
    n->payload = (int *)malloc(sizeof(int));
    if (n->payload) {
        *(n->payload) = val;
    }
    n->tag = 1;
    return n;
}

void destroy_node(struct Node *n) {
    if (!n) {
        return;
    }
    free(n->payload);
    free(n);
}

/* Freed Site #4: allocated via indirect callback into double pointer */
void alloc_via_indirect(void **out) {
    if (out) {
        *out = malloc(32);
    }
}

/* Leaked Site #1: returned, passed to a read-only helper, and dropped */
int *create_scratch(int count) {
    int *buf = (int *)malloc((__SIZE_TYPE__)count * sizeof(int));
    if (buf) {
        buf[0] = 99;
    }
    return buf;
}

int read_first(const int *buf) {
    return buf ? buf[0] : 0;
}

/* Leaked Sites #2 (g_cache struct) and #3 (g_cache->data): stored globally, never freed */
void init_global_cache(void) {
    g_cache = (struct Cache *)malloc(sizeof(struct Cache));
    if (!g_cache) {
        return;
    }
    g_cache->data = (int *)malloc(16 * sizeof(int));
    g_cache->size = 16;
    if (g_cache->data) {
        g_cache->data[0] = 7;
    }
}

int main(void) {
    int sum = 0;

    /* M1: allocated in alloc_array -> freed */
    int *arr = alloc_array(4);
    sum += read_first(arr);
    free(arr);

    /* M2 & M3: allocated in alloc_node -> both freed in destroy_node */
    struct Node *node = alloc_node(10);
    if (node && node->payload) {
        sum += *(node->payload);
    }
    destroy_node(node);

    /* M4: allocated via function pointer + out-param -> freed */
    alloc_cb_t cb = alloc_via_indirect;
    void *raw_buf = (void *)0;
    cb(&raw_buf);
    free(raw_buf);

    /* L1: leaked scratch buffer */
    int *scratch = create_scratch(8);
    sum += read_first(scratch);

    /* L2 & L3: leaked global struct and its inner data buffer */
    init_global_cache();
    if (g_cache && g_cache->data) {
        sum += g_cache->data[0];
    }

    return sum;
}