// RUN: %dxc -T ps_6_6 -E main -HV 2021 -fcgl  %s -spirv | FileCheck %s

struct S1 {
  uint f1 : 1;
  uint f2 : 8;
};

struct S2 {
  int f1 : 2;
  int f2 : 9;
};

struct S3 {
  int f1;
  int f2 : 1;
  int f3;
};

// Mixed-signedness merge: the storage unit takes the first field's (signed)
// type, so reading the unsigned field must bitcast before extracting.
struct MixedSign {
  int a : 7;
  uint b : 2;
};

// Every enum lowers to a signed 32-bit int, whatever its declared underlying
// type. `EU` is therefore unsigned in the AST but signed in SPIR-V, so the
// signedness of the storage unit can only be read off the lowered types. Both
// orderings matter: only the one whose unit is opened by the uint field puts
// the enum in a word of the opposite signedness.
enum class EU : uint { A = 0, B = 1 };

struct EnumSecond {
  uint a : 2;
  EU b : 2;
};

struct EnumFirst {
  EU a : 2;
  uint b : 2;
};

// CHECK: OpMemberName %S1 0 "f1"
// CHECK-NOT: OpMemberName %S1 1 "f2"
// CHECK: OpMemberName %S2 0 "f1"
// CHECK-NOT: OpMemberName %S2 1 "f2"
// CHECK: OpMemberName %MixedSign 0 "a"
// CHECK-NOT: OpMemberName %MixedSign 1 "b"
// CHECK: OpMemberName %EnumSecond 0 "a"
// CHECK-NOT: OpMemberName %EnumSecond 1 "b"
// CHECK: OpMemberName %EnumFirst 0 "a"
// CHECK-NOT: OpMemberName %EnumFirst 1 "b"

// CHECK: %S1 = OpTypeStruct %uint
// CHECK: %S2 = OpTypeStruct %int
// CHECK: %MixedSign = OpTypeStruct %int
// CHECK: %EnumSecond = OpTypeStruct %uint
// CHECK: %EnumFirst = OpTypeStruct %int

void main() {
  // CHECK: [[s1_var:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_S1 Function
  // CHECK: [[s2_var:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_S2 Function
  // CHECK: [[s3_var:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_S3 Function
  // CHECK: [[ms_var:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_MixedSign Function
  // CHECK: [[es_var:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_EnumSecond Function
  // CHECK: [[ef_var:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_EnumFirst Function
  S1 s1;
  S2 s2;
  S3 s3;
  MixedSign ms;
  EnumSecond es;
  EnumFirst ef;

  // CHECK: [[ptr:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[s1_var]] %int_0
  // CHECK: [[load:%[0-9]+]] = OpLoad %uint [[ptr]]
  // CHECK: [[insert:%[0-9]+]] = OpBitFieldInsert %uint [[load]] %uint_1 %uint_0 %uint_1
  // CHECK: OpStore [[ptr]] [[insert]]
  s1.f1 = 1;

  // CHECK: [[ptr_0:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[s1_var]] %int_0
  // CHECK: [[load_0:%[0-9]+]] = OpLoad %uint [[ptr_0]]
  // CHECK: [[insert_0:%[0-9]+]] = OpBitFieldInsert %uint [[load_0]] %uint_2 %uint_1 %uint_8
  // CHECK: OpStore [[ptr_0]] [[insert_0]]
  s1.f2 = 2;

  // CHECK: [[ptr_1:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s2_var]] %int_0
  // CHECK: [[load_1:%[0-9]+]] = OpLoad %int [[ptr_1]]
  // CHECK: [[insert_1:%[0-9]+]] = OpBitFieldInsert %int [[load_1]] %int_3 %uint_0 %uint_2
  // CHECK: OpStore [[ptr_1]] [[insert_1]]
  s2.f1 = 3;

  // CHECK: [[ptr_2:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s2_var]] %int_0
  // CHECK: [[load_2:%[0-9]+]] = OpLoad %int [[ptr_2]]
  // CHECK: [[insert_2:%[0-9]+]] = OpBitFieldInsert %int [[load_2]] %int_4 %uint_2 %uint_9
  // CHECK: OpStore [[ptr_2]] [[insert_2]]
  s2.f2 = 4;

  // CHECK: [[ptr_3:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[s1_var]] %int_0
  // CHECK: [[load_3:%[0-9]+]] = OpLoad %uint [[ptr_3]]
  // CHECK: [[extract:%[0-9]+]] = OpBitFieldUExtract %uint [[load_3]] %uint_0 %uint_1
  // CHECK: OpStore %t1 [[extract]]
  uint t1 = s1.f1;

  // CHECK: [[ptr_4:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[s1_var]] %int_0
  // CHECK: [[load_4:%[0-9]+]] = OpLoad %uint [[ptr_4]]
  // CHECK: [[extract_0:%[0-9]+]] = OpBitFieldUExtract %uint [[load_4]] %uint_1 %uint_8
  // CHECK: OpStore %t2 [[extract_0]]
  uint t2 = s1.f2;

  // CHECK: [[ptr_5:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s2_var]] %int_0
  // CHECK: [[load_5:%[0-9]+]] = OpLoad %int [[ptr_5]]
  // CHECK: [[extract_1:%[0-9]+]] = OpBitFieldSExtract %int [[load_5]] %uint_0 %uint_2
  // CHECK: OpStore %t3 [[extract_1]]
  int t3 = s2.f1;

  // CHECK: [[ptr_6:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s2_var]] %int_0
  // CHECK: [[load_6:%[0-9]+]] = OpLoad %int [[ptr_6]]
  // CHECK: [[extract_2:%[0-9]+]] = OpBitFieldSExtract %int [[load_6]] %uint_2 %uint_9
  // CHECK: OpStore %t4 [[extract_2]]
  int t4 = s2.f2;

  // CHECK: [[ptr_7:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s2_var]] %int_0
  // CHECK: [[load_7:%[0-9]+]] = OpLoad %int [[ptr_7]]
  // CHECK: [[extract_3:%[0-9]+]] = OpBitFieldSExtract %int [[load_7]] %uint_2 %uint_9
  // CHECK: [[cast:%[0-9]+]] = OpBitcast %uint [[extract_3]]
  // CHECK: OpStore %t5 [[cast]]
  uint t5 = s2.f2;

  // CHECK: [[ptr_8:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s3_var]] %int_0
  // CHECK: OpStore [[ptr_8]] %int_3
  s3.f1 = 3;

  // CHECK: [[ptr_9:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s3_var]] %int_1
  // CHECK: [[load_8:%[0-9]+]] = OpLoad %int [[ptr_9]]
  // CHECK: [[insert_3:%[0-9]+]] = OpBitFieldInsert %int [[load_8]] %int_4 %uint_0 %uint_1
  // CHECK: OpStore [[ptr_9]] [[insert_3]]
  s3.f2 = 4;

  // CHECK: [[ptr_10:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[s3_var]] %int_2
  // CHECK: OpStore [[ptr_10]] %int_5
  s3.f3 = 5;

  // Reading the unsigned field out of the signed storage word: bitcast before
  // the extract.
  // CHECK-NEXT: [[ptr_11:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[ms_var]] %int_0
  // CHECK-NEXT: [[load_9:%[0-9]+]] = OpLoad %int [[ptr_11]]
  // CHECK-NEXT: [[cast_0:%[0-9]+]] = OpBitcast %uint [[load_9]]
  // CHECK-NEXT: [[extract_4:%[0-9]+]] = OpBitFieldUExtract %uint [[cast_0]] %uint_7 %uint_2
  // CHECK-NEXT: OpStore %t6 [[extract_4]]
  uint t6 = ms.b;

  // Reading the signed field: same signedness as storage, no bitcast.
  // CHECK-NEXT: [[ptr_12:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[ms_var]] %int_0
  // CHECK-NEXT: [[load_10:%[0-9]+]] = OpLoad %int [[ptr_12]]
  // CHECK-NEXT: [[extract_5:%[0-9]+]] = OpBitFieldSExtract %int [[load_10]] %uint_0 %uint_7
  // CHECK-NEXT: OpStore %t7 [[extract_5]]
  int t7 = ms.a;

  // The uint field opens the word, so the enum is stored into a %uint unit:
  // the access chain is typed %uint and the value is bitcast into it.
  // CHECK: [[es_ptr:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[es_var]] %int_0
  // CHECK-NEXT: [[es_load:%[0-9]+]] = OpLoad %uint [[es_ptr]]
  // CHECK-NEXT: [[es_cast:%[0-9]+]] = OpBitcast %uint
  // CHECK-NEXT: [[es_ins:%[0-9]+]] = OpBitFieldInsert %uint [[es_load]] [[es_cast]] %uint_2 %uint_2
  // CHECK-NEXT: OpStore [[es_ptr]] [[es_ins]]
  es.b = EU::B;

  // Reading it back bitcasts the %uint word into the enum's %int before the
  // extract, then back out to the uint the expression is cast to.
  // CHECK-NEXT: [[es_ptr_0:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[es_var]] %int_0
  // CHECK-NEXT: [[es_load_0:%[0-9]+]] = OpLoad %uint [[es_ptr_0]]
  // CHECK-NEXT: [[es_cast_0:%[0-9]+]] = OpBitcast %int [[es_load_0]]
  // CHECK-NEXT: [[es_ext:%[0-9]+]] = OpBitFieldUExtract %int [[es_cast_0]] %uint_2 %uint_2
  // CHECK-NEXT: [[es_cast_1:%[0-9]+]] = OpBitcast %uint [[es_ext]]
  // CHECK-NEXT: OpStore %t8 [[es_cast_1]]
  uint t8 = (uint)es.b;

  // The enum opens the word here, so the unit is %int and the enum field needs
  // no bitcast at all.
  // CHECK: [[ef_ptr:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[ef_var]] %int_0
  // CHECK-NEXT: [[ef_load:%[0-9]+]] = OpLoad %int [[ef_ptr]]
  // CHECK-NEXT: [[ef_ins:%[0-9]+]] = OpBitFieldInsert %int [[ef_load]] {{%[0-9]+}} %uint_0 %uint_2
  // CHECK-NEXT: OpStore [[ef_ptr]] [[ef_ins]]
  ef.a = EU::B;

  // CHECK-NEXT: [[ef_ptr_0:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[ef_var]] %int_0
  // CHECK-NEXT: [[ef_load_0:%[0-9]+]] = OpLoad %int [[ef_ptr_0]]
  // CHECK-NEXT: [[ef_cast:%[0-9]+]] = OpBitcast %int %uint_2
  // CHECK-NEXT: [[ef_ins_0:%[0-9]+]] = OpBitFieldInsert %int [[ef_load_0]] [[ef_cast]] %uint_2 %uint_2
  // CHECK-NEXT: OpStore [[ef_ptr_0]] [[ef_ins_0]]
  ef.b = 2;

  // CHECK-NEXT: [[ef_ptr_1:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[ef_var]] %int_0
  // CHECK-NEXT: [[ef_load_1:%[0-9]+]] = OpLoad %int [[ef_ptr_1]]
  // CHECK-NEXT: [[ef_ext:%[0-9]+]] = OpBitFieldUExtract %int [[ef_load_1]] %uint_0 %uint_2
  // CHECK-NEXT: [[ef_cast_0:%[0-9]+]] = OpBitcast %uint [[ef_ext]]
  // CHECK-NEXT: [[ef_ptr_2:%[0-9]+]] = OpAccessChain %_ptr_Function_int [[ef_var]] %int_0
  // CHECK-NEXT: [[ef_load_2:%[0-9]+]] = OpLoad %int [[ef_ptr_2]]
  // CHECK-NEXT: [[ef_cast_1:%[0-9]+]] = OpBitcast %uint [[ef_load_2]]
  // CHECK-NEXT: [[ef_ext_0:%[0-9]+]] = OpBitFieldUExtract %uint [[ef_cast_1]] %uint_2 %uint_2
  // CHECK-NEXT: OpIAdd %uint [[ef_cast_0]] [[ef_ext_0]]
  uint t9 = (uint)ef.a + ef.b;
}

