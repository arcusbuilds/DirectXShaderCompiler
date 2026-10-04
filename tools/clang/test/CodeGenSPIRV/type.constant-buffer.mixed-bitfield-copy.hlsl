// RUN: %dxc -T ps_6_0 -E main -HV 2021 -fcgl %s -spirv | FileCheck %s

struct S {
  int a : 7;
  uint b : 2;
  uint tail;
};

ConstantBuffer<S> input;

uint main() : SV_Target {
  // Copy storage words, so tail keeps its position after the merged fields.
  // CHECK:      [[SOURCE:%[0-9]+]] = OpLoad {{%[^ ]+}} %input
  // CHECK-NEXT: [[BITS:%[0-9]+]] = OpCompositeExtract %int [[SOURCE]] 0
  // CHECK-NEXT: [[TAIL:%[0-9]+]] = OpCompositeExtract %uint [[SOURCE]] 1
  // CHECK-NEXT: [[VALUE:%[0-9]+]] = OpCompositeConstruct {{%[^ ]+}} [[BITS]] [[TAIL]]
  // CHECK-NEXT: OpStore %local [[VALUE]]
  S local = input;

  // CHECK: [[PTR:%[0-9]+]] = OpAccessChain %_ptr_Function_uint %local %int_1
  // CHECK: [[RESULT:%[0-9]+]] = OpLoad %uint [[PTR]]
  // CHECK: OpReturnValue [[RESULT]]
  return local.tail;
}
