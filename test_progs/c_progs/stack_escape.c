#include<stdlib.h>
#include<stdio.h>

int* escape() {
    int x;
    int *y = malloc(sizeof(int));
    *y = 35;
    x = *y;
    return &x;
}

int main() {
    int * x = escape();
    printf("%d\n", *x);
    return 0;
}