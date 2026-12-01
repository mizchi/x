// Native / wasm / wasm-gc implementation: delegate to the pure-MoonBit
// `moonbitlang/core/json` package, which compiles to every non-JS target.

///|
fn map_position(p : @upstream.Position) -> Position {
  { line: p.line, column: p.column, }
}

///|
fn map_parse_error(e : @upstream.ParseError) -> ParseError {
  match e {
    InvalidChar(pos, c) => InvalidChar(map_position(pos), c)
    InvalidEof => InvalidEof
    InvalidNumber(pos, s) => InvalidNumber(map_position(pos), s)
    InvalidIdentEscape(pos) => InvalidIdentEscape(map_position(pos))
    DuplicateKey(pos, key) => DuplicateKey(map_position(pos), key)
    DepthLimitExceeded => DepthLimitExceeded
  }
}

///|
/// Parses a JSON document into a `Json` value. `max_nesting_depth` defaults to
/// 1024, matching `moonbitlang/core/json`.
pub fn parse(
  input : StringView,
  max_nesting_depth~ : Int32 = 1024,
) -> Json raise ParseError {
  let parsed = @upstream.parse(input) catch {
    e => raise map_parse_error(e)
  }
  enforce_depth_limit(parsed, max_nesting_depth)
  parsed
}

///|
// RC1 switches to a stack-safe parser for deeply nested input. Check the
// wrapper's depth limit explicitly, keeping one iterator per container.
fn enforce_depth_limit(json : Json, max_depth : Int32) -> Unit raise ParseError {
  let stack = [Iter::singleton(json)]
  while stack.last() is Some(current) {
    match current.next() {
      None => ignore(stack.pop())
      Some(Array(items)) => {
        guard stack.length() <= max_depth else { raise DepthLimitExceeded }
        stack.push(items.iter())
      }
      Some(Object(entries)) => {
        guard stack.length() <= max_depth else { raise DepthLimitExceeded }
        stack.push(entries.values())
      }
      Some(_) => ()
    }
  }
}

///|
/// Returns whether `input` is a well-formed JSON document.
pub fn valid(input : StringView) -> Bool {
  @upstream.valid(input)
}

///|
/// Serializes a `Json` value. `escape_slash` (default false) escapes `/` as
/// `\/`; `indent` (default 0) pretty-prints with that many spaces per level.
pub fn stringify(
  json : Json,
  escape_slash~ : Bool = false,
  indent~ : Int32 = 0,
) -> String {
  json.stringify(escape_slash~, indent~)
}
