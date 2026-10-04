// RUN: %dxc -T cs_6_0 -E main -spirv -fcgl %s | FileCheck %s

struct S {
  uint a : 4;
  [[vk::offset(4)]] int b : 4;
};
RWStructuredBuffer<S> buffer;

// CHECK-DAG: OpDecorate %_runtimearr_S ArrayStride 8
// CHECK-DAG: OpMemberDecorate %S 0 Offset 0
// CHECK-DAG: OpMemberDecorate %S 1 Offset 4
// CHECK-DAG: %S = OpTypeStruct %uint %int
// CHECK-DAG: %S_0 = OpTypeStruct %uint %int

[numthreads(1, 1, 1)]
void main() {
  S local = buffer[0];
  buffer[1] = local;
  // CHECK: [[PTR:%[0-9]+]] = OpAccessChain %_ptr_Function_int %local %int_1
  // CHECK: [[WORD:%[0-9]+]] = OpLoad %int [[PTR]]
  // CHECK: [[VALUE:%[0-9]+]] = OpBitFieldSExtract %int [[WORD]] %uint_0 %uint_4
  buffer[2].b = local.b;
}
