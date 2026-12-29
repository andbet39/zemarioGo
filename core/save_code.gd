class_name SaveCode
## La partita scritta in una riga di testo, da portare su un altro computer o telefono.
## TRAMONTO1.<JSON compresso, in base64>.<primi 8 caratteri dell'MD5 della parte in mezzo>

const MARK := "TRAMONTO1"
const PRINT_LENGTH := 8
## Una partita intera sta sotto i 2000 byte: oltre questo limite non è una partita.
const MAX_BYTES := 65536


static func pack(data: Dictionary) -> String:
	var body := Marshalls.raw_to_base64(JSON.stringify(data).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))
	return ".".join([MARK, body, _print_of(body)])


## Vuoto se il codice non è valido. Spazi, a capo e virgolette presi incollando non contano.
static func unpack(code: String) -> Dictionary:
	var parts := RegEx.create_from_string("[^A-Za-z0-9+/=.]").sub(code, "", true).split(".")
	if parts.size() != 3 or parts[0] != MARK or parts[1] == "" or parts[2] != _print_of(parts[1]):
		return {}
	var raw := Marshalls.base64_to_raw(parts[1]).decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_DEFLATE)
	var json := JSON.new()
	if json.parse(raw.get_string_from_utf8()) != OK or not _is_game(json.data):
		return {}
	return json.data


static func _print_of(body: String) -> String:
	return body.md5_text().left(PRINT_LENGTH)


static func _is_game(data: Variant) -> bool:
	if not data is Dictionary or not data.get("flags") is Array:
		return false
	for field: String in ["room", "entry", "character"]:
		if not data.get(field, "") is String:
			return false
	for field: String in ["version", "deaths", "time"]:
		if not data.get(field, 0.0) is float:
			return false
	return true
