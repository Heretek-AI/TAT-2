extends SceneTree
## LEDGER-MAP lane regression: Black Market buy-confirm modal + Journal cards.
##
## KF015 shows an authored "Buy {item} for £{price}?" confirm step
## (ST_ThievesDen Ledger.BlackMarket.ConfirmPurchase) before the £26,275 ->
## £21,275 Mustache purchase; the port's BUY button purchased immediately.
## KF012 shows contract cards carrying the authored journal narratives
## (DT_Contracts_1_to_16 Intro/CompleteJournalEntry, e.g. Contract #2's
## "Calcutta ... Hugh Montgomery" completion text); the port's cards show the
## short authored Description instead.
##
## Failing-test-first for the LedgerUI fix. Run headless via
## tools/godot_locked.sh (serialized Godot, never outer-flocked):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_ledger_buy_confirm.gd

var _fails: int = 0
var _checks: int = 0


func _check(ok: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  ok: ", name, (" " + detail) if detail != "" else "")
	else:
		_fails += 1
		printerr("  FAIL: ", name, (" " + detail) if detail != "" else "")


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _initialize() -> void:
	await process_frame
	var ui_str: GDScript = load("res://src/ui/ui_strings.gd") as GDScript

	# B1: the authored confirm row exists (ST_ThievesDen, KF015 modal copy).
	var confirm_raw: String = str(ui_str.call(
		"st_text", "ST_ThievesDen", "Ledger.BlackMarket.ConfirmPurchase", ""))
	_check(confirm_raw.find("Buy {item} for") >= 0 and confirm_raw.find("{price}") >= 0,
		"B1 authored ConfirmPurchase row resolves",
		"row='%s'" % confirm_raw)

	# B2: the Ledger BUY button routes through a confirm modal that quotes the
	# authored row, and does NOT purchase on the first press.
	# NOTE: SaveSystem reloads / migrates the persisted user:// save on _ready,
	# so a purchase from an earlier run (the pilot save) can re-enter the
	# cosmetics list. Start from a clean catalog state every run.
	var save: Node = root.get_node_or_null("/root/SaveSystem")
	save.call("load_save")
	var backup: Dictionary = (save.get("data") as Dictionary).duplicate(true)
	var data: Dictionary = save.get("data") as Dictionary
	data["xp"] = 1500
	data["level"] = 4
	data["currency"] = 26_275
	data["completed_contracts"] = {}
	data["unlocked_tools"] = ["zipwire", "smoke_bomb"]
	data["unlocked_perks"] = ["novice_difficulty", "guildhall", "old_manor", "spider"]
	data["unlocked_cosmetics"] = []
	data["equipped_loadout"] = {}
	save.set("data", data.duplicate(true))

	var ledger_scr: GDScript = load("res://src/ui/ledger_ui.gd") as GDScript
	var ledger: Control = ledger_scr.new() as Control
	root.add_child(ledger)
	await _wait(3)
	ledger.call("_show_tab", 1)
	await _wait(2)
	ledger.call("_on_item_pressed", "Outfit.Spider.Head.MustacheA")
	await process_frame
	var funds_before: int = int(save.call("get_currency"))
	# Press the BUY button (not the executor): the KF015 confirm must open
	# first. _on_buy_pressed stays the direct executor the W6U2 suite drives.
	(ledger.get("_buy_btn") as Button).pressed.emit()
	await process_frame
	var still_owned: bool = bool(save.call("is_unlocked", "cosmetics", "Outfit.Spider.Head.MustacheA"))
	var funds_same: bool = int(save.call("get_currency")) == funds_before
	_check(not still_owned and funds_same,
		"B2 BUY press opens confirm without purchasing",
		"owned=%s funds=%d" % [str(still_owned), int(save.call("get_currency"))])

	# B3: the modal is visible and carries the authored confirm copy.
	var modal_visible: bool = bool(ledger.call("is_buy_confirm_open")) \
		if ledger.has_method("is_buy_confirm_open") else false
	var modal_text: String = str(ledger.call("buy_confirm_text")) \
		if ledger.has_method("buy_confirm_text") else ""
	_check(modal_visible and modal_text.find("Buy Mustache for") >= 0 \
			and modal_text.find("5,000") >= 0,
		"B3 confirm modal quotes the authored Buy {item} for £{price}? row",
		"text='%s'" % modal_text)

	# B4: confirming completes the KF015 purchase (£26,275 -> £21,275).
	if ledger.has_method("confirm_buy"):
		ledger.call("confirm_buy")
		await process_frame
	var bought: bool = bool(save.call("is_unlocked", "cosmetics", "Outfit.Spider.Head.MustacheA"))
	var funds_after: int = int(save.call("get_currency"))
	_check(bought and funds_after == funds_before - 5000,
		"B4 confirming the modal buys the Mustache at £5,000",
		"owned=%s funds=%d" % [str(bought), funds_after])

	# B5: cancelling leaves funds and ownership untouched.
	data["currency"] = 26_275
	(save.get("data") as Dictionary)["currency"] = 26_275
	ledger.call("_on_item_pressed", "Outfit.Spider.Head.Hair.Bob")
	(ledger.get("_buy_btn") as Button).pressed.emit()
	await process_frame
	if ledger.has_method("cancel_buy"):
		ledger.call("cancel_buy")
		await process_frame
	var bob_owned: bool = bool(save.call("is_unlocked", "cosmetics", "Outfit.Spider.Head.Hair.Bob"))
	_check(not bob_owned and int(save.call("get_currency")) == 26_275,
		"B5 cancelling the modal buys nothing",
		"owned=%s" % str(bob_owned))

	# J1: completed Contract #2's card carries the authored completion
	# narrative (KF012: "...looted from Calcutta about 50 years ago...").
	var gd: Node = root.get_node_or_null("/root/GameData")
	var qc2: Dictionary = gd.call("get_quest_contract", 2) as Dictionary
	_check(str(qc2.get("complete_journal_text", "")).find("Calcutta") >= 0,
		"J0 authored completion journal is available for Contract #2",
		"has=%s" % str(not str(qc2.get("complete_journal_text", "")).is_empty()))
	(data as Dictionary)["completed_contracts"] = {}
	(save.get("data") as Dictionary)["completed_contracts"] = {"2": {"best_score": 1000, "ghost": false}}
	ledger.call("_show_tab", 0)
	ledger.call("_refresh_journal")
	await _wait(2)
	var card_texts: Array[String] = []
	for lbl: Node in ledger.find_children("*", "Label", true, false):
		var l: Label = lbl as Label
		if l.visible and l.is_visible_in_tree() and l.text.length() > 40:
			card_texts.append(l.text)
	var shows_complete: bool = false
	for t: String in card_texts:
		if t.find("Calcutta") >= 0:
			shows_complete = true
	_check(shows_complete,
		"J1 completed Contract #2 card shows the authored completion journal",
		"long_labels=%d" % card_texts.size())
	# J2: the same contract when NOT complete shows the intro journal.
	(save.get("data") as Dictionary)["completed_contracts"] = {}
	ledger.call("_refresh_journal")
	await _wait(2)
	var card_texts2: Array[String] = []
	for lbl: Node in ledger.find_children("*", "Label", true, false):
		var l: Label = lbl as Label
		if l.visible and l.is_visible_in_tree() and l.text.length() > 40:
			card_texts2.append(l.text)
	var shows_intro: bool = false
	for t: String in card_texts2:
		if t.find("As its current holder") >= 0:
			shows_intro = true
	_check(shows_intro,
		"J2 active Contract #2 card shows the authored intro journal",
		"long_labels=%d" % card_texts2.size())

	# P0: purchase_item fails closed at cost 0 (its header contract). £0
	# catalog rows never reach BUY (unlock_catalog routes them to PURCHASED),
	# so a £0 charge can only come from a mismatched caller -- refused,
	# currency untouched, nothing unlocked. Positive control still buys.
	var funds_p0: int = int(save.call("get_currency"))
	var zero_ok: bool = bool(save.call("purchase_item", "cosmetics", "Outfit.Spider.Head.Hair.Bob", 0))
	_check(not zero_ok and int(save.call("get_currency")) == funds_p0
			and not bool(save.call("is_unlocked", "cosmetics", "Outfit.Spider.Head.Hair.Bob")),
		"P0 purchase_item(cost=0) fails closed: refused, funds untouched, nothing unlocked",
		"P0 zero-cost purchase slipped through: ok=%s funds %d->%d" % [
			str(zero_ok), funds_p0, int(save.call("get_currency"))])
	var neg_ok: bool = bool(save.call("purchase_item", "cosmetics", "Outfit.Spider.Head.Hair.Bob", -5))
	_check(not neg_ok and int(save.call("get_currency")) == funds_p0,
		"P0 purchase_item(cost<0) fails closed",
		"P0 negative-cost purchase slipped through: ok=%s" % str(neg_ok))

	save.set("data", backup)
	ledger.queue_free()
	await _wait(2)
	print("LEDGER_BUY_CONFIRM %s checks=%d fails=%d" % [
		"PASS" if _fails == 0 else "FAIL", _checks, _fails])
	quit(0 if _fails == 0 else 1)
