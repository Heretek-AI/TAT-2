class_name GdUnitTestCaseImpl
extends Node

signal completed()

var _test_case: GdUnitTestCase
var _attribute: TestCaseAttribute
var _current_iteration: int = -1
var _expect_to_interupt := false
var _timer: Timer
var _interupted := false
var _terminated := false
var _failed := false
var _parameter_resolver: GdParameterSetResolver
var _is_disposed := false
var _func_state: Variant


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _init(
	test_case: GdUnitTestCase,
	attribute: TestCaseAttribute,
	parameter_resolver: GdParameterSetResolver,
) -> void:
	set_name(test_case.test_name)
	_test_case = test_case
	_attribute = attribute
	_parameter_resolver = parameter_resolver


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func execute(p_test_parameter := Array(), p_iteration := 0) -> void:
	_failure_received(false)
	_current_iteration = p_iteration - 1
	if _current_iteration == -1:
		_set_failure_handler()
		set_timeout()

	if is_parameterized():
		execute_parameterized()
	elif not p_test_parameter.is_empty():
		update_fuzzers(p_test_parameter, p_iteration)
		_execute_test_case(test_name(), p_test_parameter)
	else:
		_execute_test_case(test_name(), [])
	await completed


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func execute_parameterized() -> void:
	_failure_received(false)
	set_timeout()

	var test_parameters := _resolve_test_paramaters(_test_case.attribute_index)
	if is_skipped():
		test_completed.call_deferred()
		return
	await _execute_test_case(test_name(), test_parameters)


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _resolve_test_paramaters(index: int) -> Array:
	var parameter_set := _parameter_resolver.get_parameters(get_parent(), index)
	if parameter_set.is_empty():
		return []
	var result := _parameter_resolver.validate(parameter_set, index)
	if result.is_error():
		do_skip(true, result.error_message())
		return []
	return parameter_set


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func dispose() -> void:
	if _is_disposed:
		return
	_is_disposed = true
	Engine.remove_meta("GD_TEST_FAILURE")
	stop_timer()
	_remove_failure_handler()
	_attribute.fuzzers.clear()


@warning_ignore("shadowed_variable_base_class", "redundant_await")
## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _execute_test_case(name: String, test_parameter: Array) -> void:
	# save the function state like GDScriptFunctionState to dispose at test timeout to prevent
	# orphan state
	_func_state = get_parent().callv(name, test_parameter)
	await _func_state
	# We need to call deferred the signal `completed` otherwise the current thread is blocked
	test_completed.call_deferred()


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func test_completed() -> void:
	completed.emit()


func update_fuzzers(input_values: Array, iteration: int) -> void:
	for fuzzer: Variant in input_values:
		if fuzzer is Fuzzer:
			fuzzer._iteration_index = iteration + 1


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func set_timeout() -> void:
	if is_instance_valid(_timer):
		return
	var time: float = _attribute.timeout / 1000.0
	_timer = Timer.new()
	add_child(_timer)
	_timer.set_name("gdunit_test_case_timer_%d" % _timer.get_instance_id())
	@warning_ignore("return_value_discarded")
	_timer.timeout.connect(do_interrupt, CONNECT_DEFERRED)
	_timer.set_one_shot(true)
	_timer.set_wait_time(time)
	_timer.set_autostart(false)
	_timer.start()


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func do_interrupt() -> void:
	_interupted = true
	# We need to dispose manually the function state here
	GdObjects.dispose_function_state(_func_state)
	if not is_expect_interupted():
		var execution_context := GdUnitExecutionContext.current()
		if is_fuzzed():
			execution_context.add_report(GdUnitReport.new()\
				.create(
					GdUnitReport.INTERUPTED,
					line_number(),
					GdAssertMessages.fuzzer_interuped(_current_iteration, "timedout"),
				))
		else:
			execution_context.add_report(GdUnitReport.new()\
				.create(
					GdUnitReport.INTERUPTED,
					line_number(),
					GdAssertMessages.test_timeout(_attribute.timeout),
				))
	test_completed.call_deferred()


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func do_terminate() -> void:
	_terminated = true
	# We need to dispose manually the function state here
	GdObjects.dispose_function_state(_func_state)
	var execution_context := GdUnitExecutionContext.current()
	execution_context.add_report(GdUnitReport.new()\
		.create(GdUnitReport.TERMINATED, line_number(), GdAssertMessages.test_session_terminated()))
	test_completed.call_deferred()


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _set_failure_handler() -> void:
	if not GdUnitSignals.instance().gdunit_set_test_failed.is_connected(_failure_received):
		@warning_ignore("return_value_discarded")
		GdUnitSignals.instance().gdunit_set_test_failed.connect(_failure_received)


func _remove_failure_handler() -> void:
	if GdUnitSignals.instance().gdunit_set_test_failed.is_connected(_failure_received):
		GdUnitSignals.instance().gdunit_set_test_failed.disconnect(_failure_received)


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _failure_received(is_failed: bool) -> void:
	# is already failed?
	if _failed:
		return
	_failed = is_failed
	Engine.set_meta("GD_TEST_FAILURE", is_failed)


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func stop_timer() -> void:
	# finish outstanding timeouts
	if is_instance_valid(_timer):
		_timer.stop()
		_timer.call_deferred("free")
		_timer = null


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func expect_to_interupt() -> void:
	_expect_to_interupt = true


func is_interupted() -> bool:
	return _interupted


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func is_expect_interupted() -> bool:
	return _expect_to_interupt


func is_terminated() -> bool:
	return _terminated


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func is_parameterized() -> bool:
	return _parameter_resolver != null


func is_skipped() -> bool:
	return _attribute.is_skipped


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func skip_info() -> String:
	return _attribute.skip_reason


func id() -> GdUnitGUID:
	return _test_case.guid


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func test_name() -> String:
	return _test_case.test_name


func line_number() -> int:
	return _test_case.line_number


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func iterations() -> int:
	return _attribute.fuzzer_iterations


func seed_value() -> int:
	return _attribute.test_seed


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func is_fuzzed() -> bool:
	return not _attribute.fuzzers.is_empty()


func fuzzer_arguments() -> Array[GdFunctionArgument]:
	return _attribute.fuzzers


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func script_path() -> String:
	return _test_case.source_file


func ResourcePath() -> String:  # gdstyle:ignore=naming/function-name-snake-case
	return _test_case.source_file


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func generate_seed() -> void:
	if _attribute.test_seed != -1:
		seed(_attribute.test_seed)


func do_skip(skipped: bool, reason: String = "") -> void:
	_attribute.is_skipped = skipped
	_attribute.skip_reason = reason


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _to_string() -> String:
	return "%s :%d (%dms)" % [get_name(), _test_case.line_number, _attribute.timeout]
