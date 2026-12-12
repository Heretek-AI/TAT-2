class_name GdUnitXMLReporterTestSessionHook
extends GdUnitBaseReporterTestSessionHook


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _init() -> void:
	super(
		JUnitXmlReportWriter.new(),
		"GdUnitXMLTestReporter",
		"The JUnit XML test reporting hook.",
		convert_report_message,
	)
	set_meta("SYSTEM_HOOK", true)


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func convert_report_message(value: String) -> String:
	return value
