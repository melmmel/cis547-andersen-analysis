#include<stdio.h>
#include<stdlib.h>

int *malloc_wrapper() {
    int *x = malloc(sizeof(int));
    return x;
}

int main() {
    int *y = malloc_wrapper();
    *y = 37;
    printf("value: %d\n", *y);
    return 0;
}