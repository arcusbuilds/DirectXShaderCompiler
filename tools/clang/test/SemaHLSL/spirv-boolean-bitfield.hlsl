// REQUIRES: spirv
// RUN: %dxc -T cs_6_0 -E main -spirv -verify %s

struct Test {
    bool a: 1;
    int b;
};

// A boolean bitfield nested inside another struct is just as unusable: the
// containing struct still lowers to a member the bitfield cannot be inserted
// into.
struct Outer {
    Test inner;
};

// Same through a base class, whose fields are not listed by Outer2 itself.
struct Outer2 : Test {
    int c;
};

// This should not have an error because it is externally visible.
RWStructuredBuffer<Test> buffer;
Test g_non_static_global;
RWStructuredBuffer<Outer> outer_buffer;
Outer g_non_static_outer;

// Global static variable
static Test g_t; // expected-error {{type 'Test' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

// Global static array
static Test g_t_arr[2]; // expected-error {{type 'Test' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

void foo(Test p) {} // expected-error {{type 'Test' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

void bar(Test p[2]) {} // expected-error {{type 'Test' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

static Outer g_o; // expected-error {{type 'Outer' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

static Outer g_o_arr[2]; // expected-error {{type 'Outer' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

static Outer2 g_o2; // expected-error {{type 'Outer2' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

void baz(Outer p) {} // expected-error {{type 'Outer' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

[numthreads(1, 1, 1)]
void main() {
    // Local variable
    Test t; // expected-error {{type 'Test' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

    // Local array
    Test t_arr[2]; // expected-error {{type 'Test' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}

    // Local variable holding the bitfield in a nested struct.
    Outer o; // expected-error {{type 'Outer' contains a boolean bitfield which is not supported for variables that are not externally visible when targeting SPIR-V}}
}
