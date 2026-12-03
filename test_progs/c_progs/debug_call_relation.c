#include<stdio.h>
#include<stdlib.h>

void swap(int **two_elt_array) {
    two_elt_array[0] = malloc(sizeof(int));
    *two_elt_array[0] = 9;
    // int *temp = two_elt_array[0];
    // two_elt_array[0] = two_elt_array[1];
    // two_elt_array[1] = temp;
}

void parent() {

    int *x = malloc(sizeof(int));
    int *y = malloc(sizeof(int));

    *x = 5;
    *y = 7;

    int *two_dim_list[] = {x, y};
    printf("before swap, first element is %d\n", *two_dim_list[0]);
    swap(two_dim_list);
    printf("after swap, first element is %d\n", *two_dim_list[0]);

    free(two_dim_list[0]);
    free(two_dim_list[1]);
}

int main() {
    parent();
    return 0;
}