; ModuleID = '../c_progs/gemini.c'
source_filename = "../c_progs/gemini.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-redhat-linux-gnu"

%struct.Node = type { ptr, ptr }

@g_global_op = dso_local global ptr @op_div, align 8, !dbg !0
@g_table = dso_local global [2 x ptr] [ptr @op_add, ptr @op_sub], align 16, !dbg !17

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @op_add(i32 noundef %a, i32 noundef %b) #0 !dbg !28 {
entry:
  %a.addr = alloca i32, align 4
  %b.addr = alloca i32, align 4
  store i32 %a, ptr %a.addr, align 4
    #dbg_declare(ptr %a.addr, !30, !DIExpression(), !31)
  store i32 %b, ptr %b.addr, align 4
    #dbg_declare(ptr %b.addr, !32, !DIExpression(), !33)
  %0 = load i32, ptr %a.addr, align 4, !dbg !34
  %1 = load i32, ptr %b.addr, align 4, !dbg !35
  %add = add nsw i32 %0, %1, !dbg !36
  ret i32 %add, !dbg !37
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @op_sub(i32 noundef %a, i32 noundef %b) #0 !dbg !38 {
entry:
  %a.addr = alloca i32, align 4
  %b.addr = alloca i32, align 4
  store i32 %a, ptr %a.addr, align 4
    #dbg_declare(ptr %a.addr, !39, !DIExpression(), !40)
  store i32 %b, ptr %b.addr, align 4
    #dbg_declare(ptr %b.addr, !41, !DIExpression(), !42)
  %0 = load i32, ptr %a.addr, align 4, !dbg !43
  %1 = load i32, ptr %b.addr, align 4, !dbg !44
  %sub = sub nsw i32 %0, %1, !dbg !45
  ret i32 %sub, !dbg !46
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @op_mul(i32 noundef %a, i32 noundef %b) #0 !dbg !47 {
entry:
  %a.addr = alloca i32, align 4
  %b.addr = alloca i32, align 4
  store i32 %a, ptr %a.addr, align 4
    #dbg_declare(ptr %a.addr, !48, !DIExpression(), !49)
  store i32 %b, ptr %b.addr, align 4
    #dbg_declare(ptr %b.addr, !50, !DIExpression(), !51)
  %0 = load i32, ptr %a.addr, align 4, !dbg !52
  %1 = load i32, ptr %b.addr, align 4, !dbg !53
  %mul = mul nsw i32 %0, %1, !dbg !54
  ret i32 %mul, !dbg !55
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @op_div(i32 noundef %a, i32 noundef %b) #0 !dbg !56 {
entry:
  %a.addr = alloca i32, align 4
  %b.addr = alloca i32, align 4
  store i32 %a, ptr %a.addr, align 4
    #dbg_declare(ptr %a.addr, !57, !DIExpression(), !58)
  store i32 %b, ptr %b.addr, align 4
    #dbg_declare(ptr %b.addr, !59, !DIExpression(), !60)
  %0 = load i32, ptr %b.addr, align 4, !dbg !61
  %cmp = icmp ne i32 %0, 0, !dbg !62
  br i1 %cmp, label %cond.true, label %cond.false, !dbg !61

cond.true:                                        ; preds = %entry
  %1 = load i32, ptr %a.addr, align 4, !dbg !63
  %2 = load i32, ptr %b.addr, align 4, !dbg !64
  %div = sdiv i32 %1, %2, !dbg !65
  br label %cond.end, !dbg !61

cond.false:                                       ; preds = %entry
  br label %cond.end, !dbg !61

cond.end:                                         ; preds = %cond.false, %cond.true
  %cond = phi i32 [ %div, %cond.true ], [ 0, %cond.false ], !dbg !61
  ret i32 %cond, !dbg !66
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @op_unused(i32 noundef %a, i32 noundef %b) #0 !dbg !67 {
entry:
  %a.addr = alloca i32, align 4
  %b.addr = alloca i32, align 4
  store i32 %a, ptr %a.addr, align 4
    #dbg_declare(ptr %a.addr, !68, !DIExpression(), !69)
  store i32 %b, ptr %b.addr, align 4
    #dbg_declare(ptr %b.addr, !70, !DIExpression(), !71)
  %0 = load i32, ptr %a.addr, align 4, !dbg !72
  %1 = load i32, ptr %b.addr, align 4, !dbg !73
  %xor = xor i32 %0, %1, !dbg !74
  ret i32 %xor, !dbg !75
}

; Function Attrs: noinline nounwind uwtable
define dso_local ptr @select_op(i32 noundef %mode) #0 !dbg !76 {
entry:
  %mode.addr = alloca i32, align 4
  %picked = alloca ptr, align 8
  store i32 %mode, ptr %mode.addr, align 4
    #dbg_declare(ptr %mode.addr, !79, !DIExpression(), !80)
    #dbg_declare(ptr %picked, !81, !DIExpression(), !82)
  %0 = load i32, ptr %mode.addr, align 4, !dbg !83
  %cmp = icmp sgt i32 %0, 0, !dbg !84
  %1 = zext i1 %cmp to i64, !dbg !85
  %cond = select i1 %cmp, ptr @op_add, ptr @op_sub, !dbg !85
  store ptr %cond, ptr %picked, align 8, !dbg !82
  %2 = load ptr, ptr %picked, align 8, !dbg !86
  ret ptr %2, !dbg !87
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @install_op(ptr noundef %slot, ptr noundef %fn) #0 !dbg !88 {
entry:
  %slot.addr = alloca ptr, align 8
  %fn.addr = alloca ptr, align 8
  store ptr %slot, ptr %slot.addr, align 8
    #dbg_declare(ptr %slot.addr, !91, !DIExpression(), !92)
  store ptr %fn, ptr %fn.addr, align 8
    #dbg_declare(ptr %fn.addr, !93, !DIExpression(), !94)
  %0 = load ptr, ptr %fn.addr, align 8, !dbg !95
  %1 = load ptr, ptr %slot.addr, align 8, !dbg !96
  store ptr %0, ptr %1, align 8, !dbg !97
  ret void, !dbg !98
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @apply_twice(ptr noundef %cb, i32 noundef %x) #0 !dbg !99 {
entry:
  %cb.addr = alloca ptr, align 8
  %x.addr = alloca i32, align 4
  %first = alloca i32, align 4
  store ptr %cb, ptr %cb.addr, align 8
    #dbg_declare(ptr %cb.addr, !102, !DIExpression(), !103)
  store i32 %x, ptr %x.addr, align 4
    #dbg_declare(ptr %x.addr, !104, !DIExpression(), !105)
    #dbg_declare(ptr %first, !106, !DIExpression(), !107)
  %0 = load ptr, ptr %cb.addr, align 8, !dbg !108
  %1 = load i32, ptr %x.addr, align 4, !dbg !109
  %call = call i32 %0(i32 noundef %1, i32 noundef 10), !dbg !108
  store i32 %call, ptr %first, align 4, !dbg !107
  %2 = load ptr, ptr %cb.addr, align 8, !dbg !110
  %3 = load i32, ptr %first, align 4, !dbg !111
  %call1 = call i32 %2(i32 noundef %3, i32 noundef 20), !dbg !110
  ret i32 %call1, !dbg !112
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @pipeline_step(ptr noundef %n, i32 noundef %depth) #0 !dbg !113 {
entry:
  %retval = alloca i32, align 4
  %n.addr = alloca ptr, align 8
  %depth.addr = alloca i32, align 4
  %a = alloca i32, align 4
  %b = alloca i32, align 4
  %fn = alloca ptr, align 8
  %c = alloca i32, align 4
  store ptr %n, ptr %n.addr, align 8
    #dbg_declare(ptr %n.addr, !116, !DIExpression(), !117)
  store i32 %depth, ptr %depth.addr, align 4
    #dbg_declare(ptr %depth.addr, !118, !DIExpression(), !119)
  %0 = load i32, ptr %depth.addr, align 4, !dbg !120
  %cmp = icmp sle i32 %0, 0, !dbg !122
  br i1 %cmp, label %if.then, label %if.end, !dbg !122

if.then:                                          ; preds = %entry
  store i32 0, ptr %retval, align 4, !dbg !123
  br label %return, !dbg !123

if.end:                                           ; preds = %entry
    #dbg_declare(ptr %a, !125, !DIExpression(), !126)
  %1 = load ptr, ptr @g_global_op, align 8, !dbg !127
  %2 = load i32, ptr %depth.addr, align 4, !dbg !128
  %call = call i32 %1(i32 noundef %2, i32 noundef 2), !dbg !127
  store i32 %call, ptr %a, align 4, !dbg !126
    #dbg_declare(ptr %b, !129, !DIExpression(), !130)
  %3 = load ptr, ptr %n.addr, align 8, !dbg !131
  %primary = getelementptr inbounds nuw %struct.Node, ptr %3, i32 0, i32 0, !dbg !132
  %4 = load ptr, ptr %primary, align 8, !dbg !132
  %5 = load i32, ptr %depth.addr, align 4, !dbg !133
  %call1 = call i32 %4(i32 noundef %5, i32 noundef 3), !dbg !131
  store i32 %call1, ptr %b, align 4, !dbg !130
    #dbg_declare(ptr %fn, !134, !DIExpression(), !135)
  %6 = load ptr, ptr %n.addr, align 8, !dbg !136
  %indirect = getelementptr inbounds nuw %struct.Node, ptr %6, i32 0, i32 1, !dbg !137
  %7 = load ptr, ptr %indirect, align 8, !dbg !137
  %8 = load ptr, ptr %7, align 8, !dbg !138
  store ptr %8, ptr %fn, align 8, !dbg !135
    #dbg_declare(ptr %c, !139, !DIExpression(), !140)
  %9 = load ptr, ptr %fn, align 8, !dbg !141
  %10 = load i32, ptr %depth.addr, align 4, !dbg !142
  %call2 = call i32 %9(i32 noundef %10, i32 noundef 4), !dbg !141
  store i32 %call2, ptr %c, align 4, !dbg !140
  %11 = load i32, ptr %a, align 4, !dbg !143
  %12 = load i32, ptr %b, align 4, !dbg !144
  %add = add nsw i32 %11, %12, !dbg !145
  %13 = load i32, ptr %c, align 4, !dbg !146
  %add3 = add nsw i32 %add, %13, !dbg !147
  %14 = load ptr, ptr %n.addr, align 8, !dbg !148
  %15 = load i32, ptr %depth.addr, align 4, !dbg !149
  %sub = sub nsw i32 %15, 1, !dbg !150
  %call4 = call i32 @pipeline_step(ptr noundef %14, i32 noundef %sub), !dbg !151
  %add5 = add nsw i32 %add3, %call4, !dbg !152
  store i32 %add5, ptr %retval, align 4, !dbg !153
  br label %return, !dbg !153

return:                                           ; preds = %if.end, %if.then
  %16 = load i32, ptr %retval, align 4, !dbg !154
  ret i32 %16, !dbg !154
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @main(i32 noundef %argc, ptr noundef %argv) #0 !dbg !155 {
entry:
  %retval = alloca i32, align 4
  %argc.addr = alloca i32, align 4
  %argv.addr = alloca ptr, align 8
  %chosen = alloca ptr, align 8
  %res = alloca i32, align 4
  %stack_fn = alloca ptr, align 8
  %node = alloca ptr, align 8
  store i32 0, ptr %retval, align 4
  store i32 %argc, ptr %argc.addr, align 4
    #dbg_declare(ptr %argc.addr, !161, !DIExpression(), !162)
  store ptr %argv, ptr %argv.addr, align 8
    #dbg_declare(ptr %argv.addr, !163, !DIExpression(), !164)
  %0 = load ptr, ptr %argv.addr, align 8, !dbg !165
  %1 = load i32, ptr %argc.addr, align 4, !dbg !166
  %cmp = icmp sgt i32 %1, 2, !dbg !168
  br i1 %cmp, label %if.then, label %if.end, !dbg !168

if.then:                                          ; preds = %entry
  store ptr @op_mul, ptr @g_global_op, align 8, !dbg !169
  br label %if.end, !dbg !171

if.end:                                           ; preds = %if.then, %entry
    #dbg_declare(ptr %chosen, !172, !DIExpression(), !173)
  %2 = load i32, ptr %argc.addr, align 4, !dbg !174
  %call = call ptr @select_op(i32 noundef %2), !dbg !175
  store ptr %call, ptr %chosen, align 8, !dbg !173
    #dbg_declare(ptr %res, !176, !DIExpression(), !177)
  %3 = load ptr, ptr %chosen, align 8, !dbg !178
  %4 = load i32, ptr %argc.addr, align 4, !dbg !179
  %call1 = call i32 @apply_twice(ptr noundef %3, i32 noundef %4), !dbg !180
  store i32 %call1, ptr %res, align 4, !dbg !177
    #dbg_declare(ptr %stack_fn, !181, !DIExpression(), !182)
  store ptr @op_mul, ptr %stack_fn, align 8, !dbg !182
  call void @install_op(ptr noundef %stack_fn, ptr noundef @op_div), !dbg !183
    #dbg_declare(ptr %node, !184, !DIExpression(), !185)
  %call2 = call ptr @malloc(i64 noundef 16) #3, !dbg !186
  store ptr %call2, ptr %node, align 8, !dbg !185
  %5 = load ptr, ptr %node, align 8, !dbg !187
  %tobool = icmp ne ptr %5, null, !dbg !187
  br i1 %tobool, label %if.end4, label %if.then3, !dbg !189

if.then3:                                         ; preds = %if.end
  store i32 1, ptr %retval, align 4, !dbg !190
  br label %return, !dbg !190

if.end4:                                          ; preds = %if.end
  %6 = load i32, ptr %argc.addr, align 4, !dbg !192
  %and = and i32 %6, 1, !dbg !193
  %idxprom = sext i32 %and to i64, !dbg !194
  %arrayidx = getelementptr inbounds [2 x ptr], ptr @g_table, i64 0, i64 %idxprom, !dbg !194
  %7 = load ptr, ptr %arrayidx, align 8, !dbg !194
  %8 = load ptr, ptr %node, align 8, !dbg !195
  %primary = getelementptr inbounds nuw %struct.Node, ptr %8, i32 0, i32 0, !dbg !196
  store ptr %7, ptr %primary, align 8, !dbg !197
  %9 = load ptr, ptr %node, align 8, !dbg !198
  %indirect = getelementptr inbounds nuw %struct.Node, ptr %9, i32 0, i32 1, !dbg !199
  store ptr %stack_fn, ptr %indirect, align 8, !dbg !200
  %10 = load ptr, ptr %node, align 8, !dbg !201
  %call5 = call i32 @pipeline_step(ptr noundef %10, i32 noundef 2), !dbg !202
  %11 = load i32, ptr %res, align 4, !dbg !203
  %add = add nsw i32 %11, %call5, !dbg !203
  store i32 %add, ptr %res, align 4, !dbg !203
  %12 = load ptr, ptr %node, align 8, !dbg !204
  call void @free(ptr noundef %12), !dbg !205
  %13 = load i32, ptr %res, align 4, !dbg !206
  store i32 %13, ptr %retval, align 4, !dbg !207
  br label %return, !dbg !207

return:                                           ; preds = %if.end4, %if.then3
  %14 = load i32, ptr %retval, align 4, !dbg !208
  ret i32 %14, !dbg !208
}

; Function Attrs: allocsize(0)
declare dso_local ptr @malloc(i64 noundef) #1

declare dso_local void @free(ptr noundef) #2

attributes #0 = { noinline nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { allocsize(0) "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { allocsize(0) }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!22, !23, !24, !25, !26}
!llvm.ident = !{!27}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "g_global_op", scope: !2, file: !3, line: 19, type: !9, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "clang version 20.1.8 (Fedora 20.1.8-4.fc42)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, retainedTypes: !4, globals: !16, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "../c_progs/gemini.c", directory: "/home/parthsarkar/Desktop/UPenn/cis5470/andersen-analysis/test_progs/llvm_progs", checksumkind: CSK_MD5, checksum: "a56dabbb08570e8619d0de7dc3c129ed")
!4 = !{!5}
!5 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !6, size: 64)
!6 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "Node", file: !3, line: 6, size: 128, elements: !7)
!7 = !{!8, !14}
!8 = !DIDerivedType(tag: DW_TAG_member, name: "primary", scope: !6, file: !3, line: 7, baseType: !9, size: 64)
!9 = !DIDerivedType(tag: DW_TAG_typedef, name: "binop_t", file: !3, line: 4, baseType: !10)
!10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !11, size: 64)
!11 = !DISubroutineType(types: !12)
!12 = !{!13, !13, !13}
!13 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!14 = !DIDerivedType(tag: DW_TAG_member, name: "indirect", scope: !6, file: !3, line: 8, baseType: !15, size: 64, offset: 64)
!15 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !9, size: 64)
!16 = !{!0, !17}
!17 = !DIGlobalVariableExpression(var: !18, expr: !DIExpression())
!18 = distinct !DIGlobalVariable(name: "g_table", scope: !2, file: !3, line: 20, type: !19, isLocal: false, isDefinition: true)
!19 = !DICompositeType(tag: DW_TAG_array_type, baseType: !9, size: 128, elements: !20)
!20 = !{!21}
!21 = !DISubrange(count: 2)
!22 = !{i32 7, !"Dwarf Version", i32 5}
!23 = !{i32 2, !"Debug Info Version", i32 3}
!24 = !{i32 1, !"wchar_size", i32 4}
!25 = !{i32 7, !"uwtable", i32 2}
!26 = !{i32 7, !"frame-pointer", i32 2}
!27 = !{!"clang version 20.1.8 (Fedora 20.1.8-4.fc42)"}
!28 = distinct !DISubprogram(name: "op_add", scope: !3, file: !3, line: 12, type: !11, scopeLine: 12, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!29 = !{}
!30 = !DILocalVariable(name: "a", arg: 1, scope: !28, file: !3, line: 12, type: !13)
!31 = !DILocation(line: 12, column: 16, scope: !28)
!32 = !DILocalVariable(name: "b", arg: 2, scope: !28, file: !3, line: 12, type: !13)
!33 = !DILocation(line: 12, column: 23, scope: !28)
!34 = !DILocation(line: 12, column: 35, scope: !28)
!35 = !DILocation(line: 12, column: 39, scope: !28)
!36 = !DILocation(line: 12, column: 37, scope: !28)
!37 = !DILocation(line: 12, column: 28, scope: !28)
!38 = distinct !DISubprogram(name: "op_sub", scope: !3, file: !3, line: 13, type: !11, scopeLine: 13, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!39 = !DILocalVariable(name: "a", arg: 1, scope: !38, file: !3, line: 13, type: !13)
!40 = !DILocation(line: 13, column: 16, scope: !38)
!41 = !DILocalVariable(name: "b", arg: 2, scope: !38, file: !3, line: 13, type: !13)
!42 = !DILocation(line: 13, column: 23, scope: !38)
!43 = !DILocation(line: 13, column: 35, scope: !38)
!44 = !DILocation(line: 13, column: 39, scope: !38)
!45 = !DILocation(line: 13, column: 37, scope: !38)
!46 = !DILocation(line: 13, column: 28, scope: !38)
!47 = distinct !DISubprogram(name: "op_mul", scope: !3, file: !3, line: 14, type: !11, scopeLine: 14, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!48 = !DILocalVariable(name: "a", arg: 1, scope: !47, file: !3, line: 14, type: !13)
!49 = !DILocation(line: 14, column: 16, scope: !47)
!50 = !DILocalVariable(name: "b", arg: 2, scope: !47, file: !3, line: 14, type: !13)
!51 = !DILocation(line: 14, column: 23, scope: !47)
!52 = !DILocation(line: 14, column: 35, scope: !47)
!53 = !DILocation(line: 14, column: 39, scope: !47)
!54 = !DILocation(line: 14, column: 37, scope: !47)
!55 = !DILocation(line: 14, column: 28, scope: !47)
!56 = distinct !DISubprogram(name: "op_div", scope: !3, file: !3, line: 15, type: !11, scopeLine: 15, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!57 = !DILocalVariable(name: "a", arg: 1, scope: !56, file: !3, line: 15, type: !13)
!58 = !DILocation(line: 15, column: 16, scope: !56)
!59 = !DILocalVariable(name: "b", arg: 2, scope: !56, file: !3, line: 15, type: !13)
!60 = !DILocation(line: 15, column: 23, scope: !56)
!61 = !DILocation(line: 15, column: 35, scope: !56)
!62 = !DILocation(line: 15, column: 37, scope: !56)
!63 = !DILocation(line: 15, column: 44, scope: !56)
!64 = !DILocation(line: 15, column: 48, scope: !56)
!65 = !DILocation(line: 15, column: 46, scope: !56)
!66 = !DILocation(line: 15, column: 28, scope: !56)
!67 = distinct !DISubprogram(name: "op_unused", scope: !3, file: !3, line: 16, type: !11, scopeLine: 16, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!68 = !DILocalVariable(name: "a", arg: 1, scope: !67, file: !3, line: 16, type: !13)
!69 = !DILocation(line: 16, column: 19, scope: !67)
!70 = !DILocalVariable(name: "b", arg: 2, scope: !67, file: !3, line: 16, type: !13)
!71 = !DILocation(line: 16, column: 26, scope: !67)
!72 = !DILocation(line: 16, column: 38, scope: !67)
!73 = !DILocation(line: 16, column: 42, scope: !67)
!74 = !DILocation(line: 16, column: 40, scope: !67)
!75 = !DILocation(line: 16, column: 31, scope: !67)
!76 = distinct !DISubprogram(name: "select_op", scope: !3, file: !3, line: 23, type: !77, scopeLine: 23, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!77 = !DISubroutineType(types: !78)
!78 = !{!9, !13}
!79 = !DILocalVariable(name: "mode", arg: 1, scope: !76, file: !3, line: 23, type: !13)
!80 = !DILocation(line: 23, column: 23, scope: !76)
!81 = !DILocalVariable(name: "picked", scope: !76, file: !3, line: 24, type: !9)
!82 = !DILocation(line: 24, column: 13, scope: !76)
!83 = !DILocation(line: 24, column: 23, scope: !76)
!84 = !DILocation(line: 24, column: 28, scope: !76)
!85 = !DILocation(line: 24, column: 22, scope: !76)
!86 = !DILocation(line: 25, column: 12, scope: !76)
!87 = !DILocation(line: 25, column: 5, scope: !76)
!88 = distinct !DISubprogram(name: "install_op", scope: !3, file: !3, line: 29, type: !89, scopeLine: 29, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!89 = !DISubroutineType(types: !90)
!90 = !{null, !15, !9}
!91 = !DILocalVariable(name: "slot", arg: 1, scope: !88, file: !3, line: 29, type: !15)
!92 = !DILocation(line: 29, column: 26, scope: !88)
!93 = !DILocalVariable(name: "fn", arg: 2, scope: !88, file: !3, line: 29, type: !9)
!94 = !DILocation(line: 29, column: 40, scope: !88)
!95 = !DILocation(line: 30, column: 13, scope: !88)
!96 = !DILocation(line: 30, column: 6, scope: !88)
!97 = !DILocation(line: 30, column: 11, scope: !88)
!98 = !DILocation(line: 31, column: 1, scope: !88)
!99 = distinct !DISubprogram(name: "apply_twice", scope: !3, file: !3, line: 34, type: !100, scopeLine: 34, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!100 = !DISubroutineType(types: !101)
!101 = !{!13, !9, !13}
!102 = !DILocalVariable(name: "cb", arg: 1, scope: !99, file: !3, line: 34, type: !9)
!103 = !DILocation(line: 34, column: 25, scope: !99)
!104 = !DILocalVariable(name: "x", arg: 2, scope: !99, file: !3, line: 34, type: !13)
!105 = !DILocation(line: 34, column: 33, scope: !99)
!106 = !DILocalVariable(name: "first", scope: !99, file: !3, line: 35, type: !13)
!107 = !DILocation(line: 35, column: 9, scope: !99)
!108 = !DILocation(line: 35, column: 17, scope: !99)
!109 = !DILocation(line: 35, column: 20, scope: !99)
!110 = !DILocation(line: 36, column: 12, scope: !99)
!111 = !DILocation(line: 36, column: 15, scope: !99)
!112 = !DILocation(line: 36, column: 5, scope: !99)
!113 = distinct !DISubprogram(name: "pipeline_step", scope: !3, file: !3, line: 40, type: !114, scopeLine: 40, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!114 = !DISubroutineType(types: !115)
!115 = !{!13, !5, !13}
!116 = !DILocalVariable(name: "n", arg: 1, scope: !113, file: !3, line: 40, type: !5)
!117 = !DILocation(line: 40, column: 32, scope: !113)
!118 = !DILocalVariable(name: "depth", arg: 2, scope: !113, file: !3, line: 40, type: !13)
!119 = !DILocation(line: 40, column: 39, scope: !113)
!120 = !DILocation(line: 41, column: 9, scope: !121)
!121 = distinct !DILexicalBlock(scope: !113, file: !3, line: 41, column: 9)
!122 = !DILocation(line: 41, column: 15, scope: !121)
!123 = !DILocation(line: 42, column: 9, scope: !124)
!124 = distinct !DILexicalBlock(scope: !121, file: !3, line: 41, column: 21)
!125 = !DILocalVariable(name: "a", scope: !113, file: !3, line: 44, type: !13)
!126 = !DILocation(line: 44, column: 9, scope: !113)
!127 = !DILocation(line: 44, column: 13, scope: !113)
!128 = !DILocation(line: 44, column: 25, scope: !113)
!129 = !DILocalVariable(name: "b", scope: !113, file: !3, line: 45, type: !13)
!130 = !DILocation(line: 45, column: 9, scope: !113)
!131 = !DILocation(line: 45, column: 13, scope: !113)
!132 = !DILocation(line: 45, column: 16, scope: !113)
!133 = !DILocation(line: 45, column: 24, scope: !113)
!134 = !DILocalVariable(name: "fn", scope: !113, file: !3, line: 46, type: !9)
!135 = !DILocation(line: 46, column: 13, scope: !113)
!136 = !DILocation(line: 46, column: 20, scope: !113)
!137 = !DILocation(line: 46, column: 23, scope: !113)
!138 = !DILocation(line: 46, column: 18, scope: !113)
!139 = !DILocalVariable(name: "c", scope: !113, file: !3, line: 47, type: !13)
!140 = !DILocation(line: 47, column: 9, scope: !113)
!141 = !DILocation(line: 47, column: 13, scope: !113)
!142 = !DILocation(line: 47, column: 16, scope: !113)
!143 = !DILocation(line: 48, column: 12, scope: !113)
!144 = !DILocation(line: 48, column: 16, scope: !113)
!145 = !DILocation(line: 48, column: 14, scope: !113)
!146 = !DILocation(line: 48, column: 20, scope: !113)
!147 = !DILocation(line: 48, column: 18, scope: !113)
!148 = !DILocation(line: 48, column: 38, scope: !113)
!149 = !DILocation(line: 48, column: 41, scope: !113)
!150 = !DILocation(line: 48, column: 47, scope: !113)
!151 = !DILocation(line: 48, column: 24, scope: !113)
!152 = !DILocation(line: 48, column: 22, scope: !113)
!153 = !DILocation(line: 48, column: 5, scope: !113)
!154 = !DILocation(line: 49, column: 1, scope: !113)
!155 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 51, type: !156, scopeLine: 51, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !2, retainedNodes: !29)
!156 = !DISubroutineType(types: !157)
!157 = !{!13, !13, !158}
!158 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !159, size: 64)
!159 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !160, size: 64)
!160 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!161 = !DILocalVariable(name: "argc", arg: 1, scope: !155, file: !3, line: 51, type: !13)
!162 = !DILocation(line: 51, column: 14, scope: !155)
!163 = !DILocalVariable(name: "argv", arg: 2, scope: !155, file: !3, line: 51, type: !158)
!164 = !DILocation(line: 51, column: 27, scope: !155)
!165 = !DILocation(line: 52, column: 11, scope: !155)
!166 = !DILocation(line: 54, column: 9, scope: !167)
!167 = distinct !DILexicalBlock(scope: !155, file: !3, line: 54, column: 9)
!168 = !DILocation(line: 54, column: 14, scope: !167)
!169 = !DILocation(line: 55, column: 21, scope: !170)
!170 = distinct !DILexicalBlock(scope: !167, file: !3, line: 54, column: 19)
!171 = !DILocation(line: 56, column: 5, scope: !170)
!172 = !DILocalVariable(name: "chosen", scope: !155, file: !3, line: 58, type: !9)
!173 = !DILocation(line: 58, column: 13, scope: !155)
!174 = !DILocation(line: 58, column: 32, scope: !155)
!175 = !DILocation(line: 58, column: 22, scope: !155)
!176 = !DILocalVariable(name: "res", scope: !155, file: !3, line: 59, type: !13)
!177 = !DILocation(line: 59, column: 9, scope: !155)
!178 = !DILocation(line: 59, column: 27, scope: !155)
!179 = !DILocation(line: 59, column: 35, scope: !155)
!180 = !DILocation(line: 59, column: 15, scope: !155)
!181 = !DILocalVariable(name: "stack_fn", scope: !155, file: !3, line: 61, type: !9)
!182 = !DILocation(line: 61, column: 13, scope: !155)
!183 = !DILocation(line: 62, column: 5, scope: !155)
!184 = !DILocalVariable(name: "node", scope: !155, file: !3, line: 64, type: !5)
!185 = !DILocation(line: 64, column: 18, scope: !155)
!186 = !DILocation(line: 64, column: 40, scope: !155)
!187 = !DILocation(line: 65, column: 10, scope: !188)
!188 = distinct !DILexicalBlock(scope: !155, file: !3, line: 65, column: 9)
!189 = !DILocation(line: 65, column: 9, scope: !188)
!190 = !DILocation(line: 66, column: 9, scope: !191)
!191 = distinct !DILexicalBlock(scope: !188, file: !3, line: 65, column: 16)
!192 = !DILocation(line: 68, column: 29, scope: !155)
!193 = !DILocation(line: 68, column: 34, scope: !155)
!194 = !DILocation(line: 68, column: 21, scope: !155)
!195 = !DILocation(line: 68, column: 5, scope: !155)
!196 = !DILocation(line: 68, column: 11, scope: !155)
!197 = !DILocation(line: 68, column: 19, scope: !155)
!198 = !DILocation(line: 69, column: 5, scope: !155)
!199 = !DILocation(line: 69, column: 11, scope: !155)
!200 = !DILocation(line: 69, column: 20, scope: !155)
!201 = !DILocation(line: 71, column: 26, scope: !155)
!202 = !DILocation(line: 71, column: 12, scope: !155)
!203 = !DILocation(line: 71, column: 9, scope: !155)
!204 = !DILocation(line: 72, column: 10, scope: !155)
!205 = !DILocation(line: 72, column: 5, scope: !155)
!206 = !DILocation(line: 73, column: 12, scope: !155)
!207 = !DILocation(line: 73, column: 5, scope: !155)
!208 = !DILocation(line: 74, column: 1, scope: !155)
