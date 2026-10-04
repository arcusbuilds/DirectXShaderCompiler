// RUN: %dxc -T cs_6_0 -E main -HV 2021 -fcgl  %s -spirv | FileCheck %s

struct Base {
  uint base;
};

struct Derived : Base {
  uint a;
  uint b : 3;
  uint c : 3;
  uint d;
};

RWStructuredBuffer<Derived> g_probes : register(u0);

// Mixed-signedness merge: the storage unit takes the first field's (signed)
// type, so an init list must bitcast the unsigned field before inserting it.
struct MixedInit {
  int a : 7;
  uint b : 2;
};

RWStructuredBuffer<MixedInit> g_mixed : register(u1);

// decomposeToScalars walks the AST fields of a struct being flattened (e.g.
// for a cast) and must extract each merged bitfield with its storage unit's
// type, not its own: `pad` forces a second storage unit so the
// storageFieldIndex reset between units is exercised, not just the first.
struct MixedFlat {
   int a : 7;
  uint b : 2;
  float pad;
  uint c : 3;
   int d : 4;
};

RWStructuredBuffer<MixedFlat> g_flat : register(u2);
RWStructuredBuffer<uint4> g_out : register(u3);

[numthreads(64u, 1u, 1u)]
void main(uint3 dispatchThreadId : SV_DispatchThreadID) {

// CHECK:     [[p:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_Derived_0 Function
// CHECK:     [[m:%[a-zA-Z0-9_]+]] = OpVariable %_ptr_Function_MixedInit_0 Function
  Derived p;

// CHECK:   [[tmp:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[p]] %int_0 %int_0
// CHECK:                  OpStore [[tmp]] %uint_5
  p.base = 5;

// CHECK:   [[tmp_1:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[p]] %int_1
// CHECK:                  OpStore [[tmp_1]] %uint_1
  p.a = 1;

// CHECK:   [[tmp_2:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[p]] %int_2
// CHECK: [[value:%[0-9]+]] = OpLoad %uint [[tmp_2]]
// CHECK: [[value_0:%[0-9]+]] = OpBitFieldInsert %uint [[value]] %uint_2 %uint_0 %uint_3
// CHECK:                  OpStore [[tmp_2]] [[value_0]]
  p.b = 2;

// CHECK:   [[tmp_3:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[p]] %int_2
// CHECK: [[value_1:%[0-9]+]] = OpLoad %uint [[tmp_3]]
// CHECK: [[value_2:%[0-9]+]] = OpBitFieldInsert %uint [[value_1]] %uint_3 %uint_3 %uint_3
// CHECK:                  OpStore [[tmp_3]] [[value_2]]
  p.c = 3;

// CHECK:   [[tmp_4:%[0-9]+]] = OpAccessChain %_ptr_Function_uint [[p]] %int_3
// CHECK:                  OpStore [[tmp_4]] %uint_4
  p.d = 4;


// CHECK:     [[p_0:%[0-9]+]] = OpLoad %Derived_0 [[p]]
// CHECK:   [[ptr:%[0-9]+]] = OpAccessChain %_ptr_Uniform_Derived %g_probes %int_0 %uint_0
// CHECK:   [[tmp_5:%[0-9]+]] = OpCompositeExtract %Base_0 [[p_0]] 0
// CHECK:   [[tmp_6:%[0-9]+]] = OpCompositeExtract %uint [[tmp_5]] 0
// CHECK:  [[base:%[0-9]+]] = OpCompositeConstruct %Base [[tmp_6]]
// CHECK:  [[mem1:%[0-9]+]] = OpCompositeExtract %uint [[p_0]] 1
// CHECK:  [[mem2:%[0-9]+]] = OpCompositeExtract %uint [[p_0]] 2
// CHECK:  [[mem3:%[0-9]+]] = OpCompositeExtract %uint [[p_0]] 3
// CHECK:   [[tmp_7:%[0-9]+]] = OpCompositeConstruct %Derived [[base]] [[mem1]] [[mem2]] [[mem3]]
// CHECK:                  OpStore [[ptr]] [[tmp_7]]
	g_probes[0] = p;

// The init list folds a and b into one storage word: bitcast the unsigned
// field's constant to the storage type before inserting it.
// CHECK:  [[cast_m:%[0-9]+]] = OpBitcast %int %uint_2
// CHECK:[[insert_m:%[0-9]+]] = OpBitFieldInsert %int %int_3 [[cast_m]] %uint_7 %uint_2
// CHECK: [[ctor_m:%[0-9]+]] = OpCompositeConstruct %MixedInit_0 [[insert_m]]
// CHECK:                  OpStore [[m]] [[ctor_m]]
	MixedInit m = { 3, 2 };

// CHECK:   [[m_0:%[0-9]+]] = OpLoad %MixedInit_0 [[m]]
// CHECK: [[ptr_m:%[0-9]+]] = OpAccessChain %_ptr_Uniform_MixedInit %g_mixed %int_0 %uint_0
// CHECK: [[mem_m:%[0-9]+]] = OpCompositeExtract %int [[m_0]] 0
// CHECK:[[ctor_m2:%[0-9]+]] = OpCompositeConstruct %MixedInit [[mem_m]]
// CHECK:                  OpStore [[ptr_m]] [[ctor_m2]]
	g_mixed[0] = m;

// The a/b storage word is %int (a opens it); the c/d storage word is %uint
// (c opens it). Flattening to a scalar list must extract b with %int
// (the unit's type, not b's own %uint) and d with %uint (not d's own %int).
// CHECK:  [[flat_ptr:%[0-9]+]] = OpAccessChain %_ptr_Uniform_MixedFlat %g_flat %int_0 %uint_0
// CHECK: [[flat_load:%[0-9]+]] = OpLoad %MixedFlat [[flat_ptr]]
// CHECK:   [[flat_a:%[0-9]+]] = OpCompositeExtract %int [[flat_load]] 0
// CHECK:   [[flat_b:%[0-9]+]] = OpCompositeExtract %int [[flat_load]] 0
// CHECK: [[flat_pad:%[0-9]+]] = OpCompositeExtract %float [[flat_load]] 1
// CHECK:   [[flat_c:%[0-9]+]] = OpCompositeExtract %uint [[flat_load]] 2
// CHECK:   [[flat_d:%[0-9]+]] = OpCompositeExtract %uint [[flat_load]] 2
// CHECK:  [[flat_a_u:%[0-9]+]] = OpBitcast %uint [[flat_a]]
// CHECK:  [[flat_b_u:%[0-9]+]] = OpBitcast %uint [[flat_b]]
// CHECK: [[flat_pad_u:%[0-9]+]] = OpConvertFToU %uint [[flat_pad]]
// CHECK:   [[out_ctor:%[0-9]+]] = OpCompositeConstruct %v4uint [[flat_a_u]] [[flat_b_u]] [[flat_pad_u]] [[flat_c]]
// CHECK:    [[out_ptr:%[0-9]+]] = OpAccessChain %_ptr_Uniform_v4uint %g_out %int_0 %uint_0
// CHECK:                  OpStore [[out_ptr]] [[out_ctor]]
	g_out[0] = (uint4)g_flat[0];
}

