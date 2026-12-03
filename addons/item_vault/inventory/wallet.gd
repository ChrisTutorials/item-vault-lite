class_name Wallet
extends RefCounted

## Currency container: a balance per StringName id (e.g. &"coins", &"gems").
## Standalone or an Inventory sub-component.
##
## No implicit cap; games enforce caps externally via can_afford / add /
## remove round-trips. Mutations are atomic: add/remove return the new balance
## or a negative number on failure, so callers can roll back.

## Emitted whenever any currency's balance changes.
## payload: { "currency": StringName, "old": int, "new": int }
signal currency_changed(currency: StringName, old_balance: int, new_balance: int)

## Currency id → balance. Read via get_balance; mutate via add/remove/set_balance.
var _balances: Dictionary = {}

## Returns the balance for [param currency] (0 if unknown currency).
func get_balance(p_currency: StringName) -> int:
	if p_currency == &"":
		return 0
	return int(_balances.get(p_currency, 0))

## True when the wallet holds at least `amount` (always true for amount <= 0).
func can_afford(p_currency: StringName, p_amount: int) -> bool:
	if p_amount <= 0:
		return true
	return get_balance(p_currency) >= p_amount

## Copy of the balance dict (currency id → int); mutating the copy is safe.
func balances() -> Dictionary:
	return _balances.duplicate()

## Returns a list of currency ids the wallet has any positive balance of.
func currencies() -> Array[StringName]:
	var out: Array[StringName] = []
	for key in _balances.keys():
		if int(_balances[key]) > 0:
			out.append(StringName(key))
	return out

## Add `amount` (negative removes). Returns the new balance or -1 when the
## currency id is empty or the result would go negative. Emits `currency_changed` on change.
func add(p_currency: StringName, p_amount: int) -> int:
	if p_currency == &"":
		return -1
	var old_balance := get_balance(p_currency)
	var new_balance := old_balance + p_amount
	if new_balance < 0:
		return -1
	if new_balance == old_balance:
		return new_balance
	_balances[p_currency] = new_balance
	currency_changed.emit(p_currency, old_balance, new_balance)
	return new_balance

## Remove up to `amount`, returning the amount actually removed (may be less
## than requested). 0 when the currency is unknown or the amount is non-positive.
func remove(p_currency: StringName, p_amount: int) -> int:
	if p_amount <= 0 or p_currency == &"":
		return 0
	var old_balance: int = get_balance(p_currency)
	if old_balance <= 0:
		return 0
	var taken: int = min(p_amount, old_balance)
	var new_balance: int = old_balance - taken
	if new_balance != old_balance:
		_balances[p_currency] = new_balance
		currency_changed.emit(p_currency, old_balance, new_balance)
	# Cleanup zero entries to keep the dict sparse.
	if new_balance == 0:
		_balances.erase(p_currency)
	return taken

## Set a balance, clamping negatives to 0. Returns the new balance or -1 for
## an empty id. Emits `currency_changed` on change.
func set_balance(p_currency: StringName, p_amount: int) -> int:
	if p_currency == &"":
		return -1
	if p_amount < 0:
		p_amount = 0
	var old_balance := get_balance(p_currency)
	if p_amount == old_balance:
		return old_balance
	# Erase zero entries to keep the dict sparse, matching remove() (issue #224).
	if p_amount == 0:
		_balances.erase(p_currency)
	else:
		_balances[p_currency] = p_amount
	currency_changed.emit(p_currency, old_balance, p_amount)
	return p_amount

## Clear all balances, emitting one `currency_changed` per cleared non-zero currency.
func clear() -> void:
	# Report the true pre-clear balance; the old implementation hard-coded 0 (#224).

	var affected: Array = []  # of [currency, old_balance]
	for currency in _balances.keys():
		var old_balance := int(_balances[currency])
		if old_balance != 0:
			affected.append([StringName(currency), old_balance])
	_balances.clear()
	for entry in affected:
		currency_changed.emit(entry[0], entry[1], 0)

## Transfer up to `amount` from `other` to this wallet, returning the amount
## actually transferred (limited by `other`'s balance; 0 on invalid input).
## Both wallets emit `currency_changed` when balances change.
func transfer_from(p_other: Wallet, p_currency: StringName, p_amount: int) -> int:
	if p_other == null or p_currency == &"" or p_amount <= 0:
		return 0
	if not p_other.can_afford(p_currency, p_amount):
		# Take whatever is available.
		p_amount = p_other.get_balance(p_currency)
		if p_amount <= 0:
			return 0
	var taken := p_other.remove(p_currency, p_amount)
	if taken <= 0:
		return 0
	var result := add(p_currency, taken)
	if result < 0:
		# Defensive rollback; shouldn't happen since the same amount was just removed.

		p_other.add(p_currency, taken)
		return 0
	return taken

## Add every balance from `other` into this wallet and clear it on success.
## Returns the number of currencies merged.
func merge_from(p_other: Wallet) -> int:
	if p_other == null:
		return 0
	var n := 0
	for currency in p_other.currencies():
		var bal := p_other.get_balance(currency)
		if add(currency, bal) >= 0:
			p_other.remove(currency, bal)
			n += 1
	return n

## Returns a dict suitable for serialisation. Currency ids are strings.
func to_dict() -> Dictionary:
	var d: Dictionary = {}
	for currency in _balances.keys():
		var bal := int(_balances[currency])
		if bal != 0:
			d[String(currency)] = bal
	return d

## Restore from a `to_dict()` shape. Balances not in the dict are preserved
## unless `clear_first` is true.
func from_dict(p_data: Dictionary, p_clear_first: bool = false) -> void:
	if p_clear_first:
		clear()
	for key in p_data.keys():
		var currency := StringName(String(key))
		var amount := int(p_data[key])
		if amount < 0:
			amount = 0
		set_balance(currency, amount)
