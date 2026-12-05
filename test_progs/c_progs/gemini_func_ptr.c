void *malloc(__SIZE_TYPE__ size);
void free(void *ptr);

typedef int (*binop_t)(int, int);

struct Node {
    binop_t primary;
    binop_t *indirect;
};

/* Leaf target functions */
int op_add(int a, int b) { return a + b; }
int op_sub(int a, int b) { return a - b; }
int op_mul(int a, int b) { return a * b; }
int op_div(int a, int b) { return b != 0 ? a / b : 0; }
int op_unused(int a, int b) { return a ^ b; } /* Should have 0 incoming edges */

/* Global function pointer & global dispatch table */
binop_t g_global_op = op_div;
binop_t g_table[2] = { op_add, op_sub };

/* Tests Select / Phi merging and Ret constraints */
binop_t select_op(int mode) {
    binop_t picked = (mode > 0) ? op_add : op_sub;
    return picked;
}

/* Tests Store through a pointer-to-function-pointer */
void install_op(binop_t *slot, binop_t fn) {
    *slot = fn;
}

/* Tests higher-order callback parameter propagation */
int apply_twice(binop_t cb, int x) {
    int first = cb(x, 10);
    return cb(first, 20);
}

/* Tests global fptr calls, struct field loads, double-ptr derefs, and recursion */
int pipeline_step(struct Node *n, int depth) {
    if (depth <= 0) {
        return 0;
    }
    int a = g_global_op(depth, 2);
    int b = n->primary(depth, 3);
    binop_t fn = *(n->indirect);
    int c = fn(depth, 4);
    return a + b + c + pipeline_step(n, depth - 1);
}

int main(int argc, char **argv) {
    (void)argv;

    if (argc > 2) {
        g_global_op = op_mul;
    }

    binop_t chosen = select_op(argc);
    int res = apply_twice(chosen, argc);

    binop_t stack_fn = op_mul;
    install_op(&stack_fn, op_div);

    struct Node *node = (struct Node *)malloc(sizeof(struct Node));
    if (!node) {
        return 1;
    }
    node->primary = g_table[argc & 1];
    node->indirect = &stack_fn;

    res += pipeline_step(node, 2);
    free(node);
    return res;
}
