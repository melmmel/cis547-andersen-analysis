; ModuleID = 'test_progs/c_progs/debug_call_relation.c'
source_filename = "test_progs/c_progs/debug_call_relation.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-redhat-linux-gnu"

@.str = private unnamed_addr constant [34 x i8] c"before swap, first element is %d\0A\00", align 1, !dbg !0
@.str.1 = private unnamed_addr constant [33 x i8] c"after swap, first element is %d\0A\00", align 1, !dbg !7

; Function Attrs: noinline nounwind optnone uwtable
define dso_local void @swap(ptr noundef %two_elt_array) #0 !dbg !20 {
entry:
  %two_elt_array.addr = alloca ptr, align 8
  store ptr %two_elt_array, ptr %two_elt_array.addr, align 8
    #dbg_declare(ptr %two_elt_array.addr, !27, !DIExpression(), !28)
  %call = call noalias ptr @malloc(i64 noundef 4) #4, !dbg !29
  %0 = load ptr, ptr %two_elt_array.addr, align 8, !dbg !30
  %arrayidx = getelementptr inbounds ptr, ptr %0, i64 0, !dbg !30
  store ptr %call, ptr %arrayidx, align 8, !dbg !31
  %1 = load ptr, ptr %two_elt_array.addr, align 8, !dbg !32
  %arrayidx1 = getelementptr inbounds ptr, ptr %1, i64 0, !dbg !32
  %2 = load ptr, ptr %arrayidx1, align 8, !dbg !32
  store i32 9, ptr %2, align 4, !dbg !33
  ret void, !dbg !34
}

; Function Attrs: nounwind allocsize(0)
declare dso_local noalias ptr @malloc(i64 noundef) #1

; Function Attrs: noinline nounwind optnone uwtable
define dso_local void @parent() #0 !dbg !35 {
entry:
  %x = alloca ptr, align 8
  %y = alloca ptr, align 8
  %two_dim_list = alloca [2 x ptr], align 16
    #dbg_declare(ptr %x, !38, !DIExpression(), !39)
  %call = call noalias ptr @malloc(i64 noundef 4) #4, !dbg !40
  store ptr %call, ptr %x, align 8, !dbg !39
    #dbg_declare(ptr %y, !41, !DIExpression(), !42)
  %call1 = call noalias ptr @malloc(i64 noundef 4) #4, !dbg !43
  store ptr %call1, ptr %y, align 8, !dbg !42
  %0 = load ptr, ptr %x, align 8, !dbg !44
  store i32 5, ptr %0, align 4, !dbg !45
  %1 = load ptr, ptr %y, align 8, !dbg !46
  store i32 7, ptr %1, align 4, !dbg !47
    #dbg_declare(ptr %two_dim_list, !48, !DIExpression(), !52)
  %2 = load ptr, ptr %x, align 8, !dbg !53
  store ptr %2, ptr %two_dim_list, align 8, !dbg !54
  %arrayinit.element = getelementptr inbounds ptr, ptr %two_dim_list, i64 1, !dbg !54
  %3 = load ptr, ptr %y, align 8, !dbg !55
  store ptr %3, ptr %arrayinit.element, align 8, !dbg !54
  %arrayidx = getelementptr inbounds [2 x ptr], ptr %two_dim_list, i64 0, i64 0, !dbg !56
  %4 = load ptr, ptr %arrayidx, align 16, !dbg !56
  %5 = load i32, ptr %4, align 4, !dbg !57
  %call2 = call i32 (ptr, ...) @printf(ptr noundef @.str, i32 noundef %5), !dbg !58
  %arraydecay = getelementptr inbounds [2 x ptr], ptr %two_dim_list, i64 0, i64 0, !dbg !59
  call void @swap(ptr noundef %arraydecay), !dbg !60
  %arrayidx3 = getelementptr inbounds [2 x ptr], ptr %two_dim_list, i64 0, i64 0, !dbg !61
  %6 = load ptr, ptr %arrayidx3, align 16, !dbg !61
  %7 = load i32, ptr %6, align 4, !dbg !62
  %call4 = call i32 (ptr, ...) @printf(ptr noundef @.str.1, i32 noundef %7), !dbg !63
  %arrayidx5 = getelementptr inbounds [2 x ptr], ptr %two_dim_list, i64 0, i64 0, !dbg !64
  %8 = load ptr, ptr %arrayidx5, align 16, !dbg !64
  call void @free(ptr noundef %8) #5, !dbg !65
  %arrayidx6 = getelementptr inbounds [2 x ptr], ptr %two_dim_list, i64 0, i64 1, !dbg !66
  %9 = load ptr, ptr %arrayidx6, align 8, !dbg !66
  call void @free(ptr noundef %9) #5, !dbg !67
  ret void, !dbg !68
}

declare dso_local i32 @printf(ptr noundef, ...) #2

; Function Attrs: nounwind
declare dso_local void @free(ptr noundef) #3

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 !dbg !69 {
entry:
  %retval = alloca i32, align 4
  store i32 0, ptr %retval, align 4
  call void @parent(), !dbg !72
  ret i32 0, !dbg !73
}

attributes #0 = { noinline nounwind optnone uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind allocsize(0) "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind allocsize(0) }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!12}
!llvm.module.flags = !{!14, !15, !16, !17, !18}
!llvm.ident = !{!19}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 21, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "test_progs/c_progs/debug_call_relation.c", directory: "/home/parthsarkar/Desktop/UPenn/cis5470/andersen-analysis", checksumkind: CSK_MD5, checksum: "ef82e72ad8e5c738623789e174760ff1")
!3 = !DICompositeType(tag: DW_TAG_array_type, baseType: !4, size: 272, elements: !5)
!4 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!5 = !{!6}
!6 = !DISubrange(count: 34)
!7 = !DIGlobalVariableExpression(var: !8, expr: !DIExpression())
!8 = distinct !DIGlobalVariable(scope: null, file: !2, line: 23, type: !9, isLocal: true, isDefinition: true)
!9 = !DICompositeType(tag: DW_TAG_array_type, baseType: !4, size: 264, elements: !10)
!10 = !{!11}
!11 = !DISubrange(count: 33)
!12 = distinct !DICompileUnit(language: DW_LANG_C11, file: !2, producer: "clang version 20.1.8 (Fedora 20.1.8-4.fc42)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, globals: !13, splitDebugInlining: false, nameTableKind: None)
!13 = !{!0, !7}
!14 = !{i32 7, !"Dwarf Version", i32 5}
!15 = !{i32 2, !"Debug Info Version", i32 3}
!16 = !{i32 1, !"wchar_size", i32 4}
!17 = !{i32 7, !"uwtable", i32 2}
!18 = !{i32 7, !"frame-pointer", i32 2}
!19 = !{!"clang version 20.1.8 (Fedora 20.1.8-4.fc42)"}
!20 = distinct !DISubprogram(name: "swap", scope: !2, file: !2, line: 4, type: !21, scopeLine: 4, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !12, retainedNodes: !26)
!21 = !DISubroutineType(types: !22)
!22 = !{null, !23}
!23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !24, size: 64)
!24 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !25, size: 64)
!25 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!26 = !{}
!27 = !DILocalVariable(name: "two_elt_array", arg: 1, scope: !20, file: !2, line: 4, type: !23)
!28 = !DILocation(line: 4, column: 17, scope: !20)
!29 = !DILocation(line: 5, column: 24, scope: !20)
!30 = !DILocation(line: 5, column: 5, scope: !20)
!31 = !DILocation(line: 5, column: 22, scope: !20)
!32 = !DILocation(line: 6, column: 6, scope: !20)
!33 = !DILocation(line: 6, column: 23, scope: !20)
!34 = !DILocation(line: 10, column: 1, scope: !20)
!35 = distinct !DISubprogram(name: "parent", scope: !2, file: !2, line: 12, type: !36, scopeLine: 12, spFlags: DISPFlagDefinition, unit: !12, retainedNodes: !26)
!36 = !DISubroutineType(types: !37)
!37 = !{null}
!38 = !DILocalVariable(name: "x", scope: !35, file: !2, line: 14, type: !24)
!39 = !DILocation(line: 14, column: 10, scope: !35)
!40 = !DILocation(line: 14, column: 14, scope: !35)
!41 = !DILocalVariable(name: "y", scope: !35, file: !2, line: 15, type: !24)
!42 = !DILocation(line: 15, column: 10, scope: !35)
!43 = !DILocation(line: 15, column: 14, scope: !35)
!44 = !DILocation(line: 17, column: 6, scope: !35)
!45 = !DILocation(line: 17, column: 8, scope: !35)
!46 = !DILocation(line: 18, column: 6, scope: !35)
!47 = !DILocation(line: 18, column: 8, scope: !35)
!48 = !DILocalVariable(name: "two_dim_list", scope: !35, file: !2, line: 20, type: !49)
!49 = !DICompositeType(tag: DW_TAG_array_type, baseType: !24, size: 128, elements: !50)
!50 = !{!51}
!51 = !DISubrange(count: 2)
!52 = !DILocation(line: 20, column: 10, scope: !35)
!53 = !DILocation(line: 20, column: 28, scope: !35)
!54 = !DILocation(line: 20, column: 27, scope: !35)
!55 = !DILocation(line: 20, column: 31, scope: !35)
!56 = !DILocation(line: 21, column: 51, scope: !35)
!57 = !DILocation(line: 21, column: 50, scope: !35)
!58 = !DILocation(line: 21, column: 5, scope: !35)
!59 = !DILocation(line: 22, column: 10, scope: !35)
!60 = !DILocation(line: 22, column: 5, scope: !35)
!61 = !DILocation(line: 23, column: 50, scope: !35)
!62 = !DILocation(line: 23, column: 49, scope: !35)
!63 = !DILocation(line: 23, column: 5, scope: !35)
!64 = !DILocation(line: 25, column: 10, scope: !35)
!65 = !DILocation(line: 25, column: 5, scope: !35)
!66 = !DILocation(line: 26, column: 10, scope: !35)
!67 = !DILocation(line: 26, column: 5, scope: !35)
!68 = !DILocation(line: 27, column: 1, scope: !35)
!69 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 29, type: !70, scopeLine: 29, spFlags: DISPFlagDefinition, unit: !12)
!70 = !DISubroutineType(types: !71)
!71 = !{!25}
!72 = !DILocation(line: 30, column: 5, scope: !69)
!73 = !DILocation(line: 31, column: 5, scope: !69)
