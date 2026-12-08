; ModuleID = 'test_progs/c_progs/stack_escape/gemini_direct_ret_ok.c'
source_filename = "test_progs/c_progs/stack_escape/gemini_direct_ret_ok.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-redhat-linux-gnu"

@g_safe = dso_local global i32 10, align 4
@g_ptr = dso_local global ptr @g_safe, align 8

; Function Attrs: noinline nounwind optnone uwtable
define dso_local void @child() #0 {
  %1 = alloca i32, align 4
  store i32 42, ptr %1, align 4
  store ptr %1, ptr @g_ptr, align 8
  %2 = load ptr, ptr @g_ptr, align 8
  %3 = load i32, ptr %2, align 4
  %4 = add nsw i32 %3, 1
  store i32 %4, ptr %2, align 4
  store ptr @g_safe, ptr @g_ptr, align 8
  ret void
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  call void @child()
  %2 = load ptr, ptr @g_ptr, align 8
  %3 = load i32, ptr %2, align 4
  ret i32 %3
}

attributes #0 = { noinline nounwind optnone uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }

!llvm.module.flags = !{!0, !1, !2}
!llvm.ident = !{!3}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 7, !"uwtable", i32 2}
!2 = !{i32 7, !"frame-pointer", i32 2}
!3 = !{!"clang version 20.1.8 (Fedora 20.1.8-4.fc42)"}
