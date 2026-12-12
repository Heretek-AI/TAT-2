class_name GdUnitMockFunctionDoubler
extends GdFunctionDoubler


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func double(func_descriptor: GdFunctionDescriptor) -> PackedStringArray:
	return GdUnitFunctionDoublerBuilder.new(func_descriptor)\
		.with_prepare_block()\
		.with_verify_block()\
		.with_mocked_return_value()\
		.build()
