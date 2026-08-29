// RUN: %dxc -T vs_6_6 -E main -HV 2021 -fcgl  %s -spirv | FileCheck %s

// CHECK: [[type_S:%[a-zA-Z0-9_]+]] = OpTypeStruct %uint %uint %uint
// CHECK: [[rarr_S:%[a-zA-Z0-9_]+]] = OpTypeRuntimeArray [[type_S]]
// CHECK: [[buffer:%[a-zA-Z0-9_]+]] = OpTypeStruct [[rarr_S]]
// CHECK: [[ptr_buffer:%[a-zA-Z0-9_]+]] = OpTypePointer Uniform [[buffer]]
struct S {
    uint f1;
    uint f2 : 1;
    uint f3 : 1;
    uint f4;
};

// CHECK: [[var_buffer:%[a-zA-Z0-9_]+]] = OpVariable [[ptr_buffer]] Uniform
StructuredBuffer<S> buffer;

// Mixed-signedness merge on a non-Function storage class: the access chain
// is typed after the storage unit (here %int, opened by f1), so writing the
// unsigned field bitcasts into it and reading it back bitcasts out.
struct SM { int f1 : 7; uint f2 : 2; };
RWStructuredBuffer<SM> mixed;

void main(uint id : A) {
  // CHECK: [[id:%[0-9]+]] = OpLoad %uint %id
  // CHECK: [[ptr:%[0-9]+]] = OpAccessChain %_ptr_Uniform_uint [[var_buffer]] %int_0 [[id]] %int_1
  // CHECK: [[value:%[0-9]+]] = OpLoad %uint [[ptr]]
  // CHECK: [[value_0:%[0-9]+]] = OpBitFieldUExtract %uint [[value]] %uint_1 %uint_1
  // CHECK: OpStore %tmp [[value_0]]
  uint tmp = buffer[id].f3;

  // CHECK: [[mix_ptr:%[0-9]+]] = OpAccessChain %_ptr_Uniform_int %mixed %int_0 %uint_0 %int_0
  // CHECK: [[mix_load:%[0-9]+]] = OpLoad %int [[mix_ptr]]
  // CHECK: [[mix_cast:%[0-9]+]] = OpBitcast %int %uint_2
  // CHECK: [[mix_ins:%[0-9]+]] = OpBitFieldInsert %int [[mix_load]] [[mix_cast]] %uint_7 %uint_2
  // CHECK: OpStore [[mix_ptr]] [[mix_ins]]
  mixed[0].f2 = 2;

  // CHECK: [[mix_ptr_0:%[0-9]+]] = OpAccessChain %_ptr_Uniform_int %mixed %int_0 %uint_1 %int_0
  // CHECK: [[mix_load_0:%[0-9]+]] = OpLoad %int [[mix_ptr_0]]
  // CHECK: [[mix_cast_0:%[0-9]+]] = OpBitcast %uint [[mix_load_0]]
  // CHECK: [[mix_ext:%[0-9]+]] = OpBitFieldUExtract %uint [[mix_cast_0]] %uint_7 %uint_2
  // CHECK: OpStore %u [[mix_ext]]
  uint u = mixed[1].f2;
}
