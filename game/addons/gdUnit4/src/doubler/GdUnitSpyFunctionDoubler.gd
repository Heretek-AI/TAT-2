class_name GdUnitSpyFunctionDoubler
extends GdFunctionDoubler


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func double(func_descriptor: GdFunctionDescriptor) -> PackedStringArray:
	return GdUnitFunctionDoublerBuilder.new(func_descriptor)\
		.with_verify_block()\
		.build()
