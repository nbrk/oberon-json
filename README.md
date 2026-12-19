# JSON for Oberon-07 (OBNC)

A small, strict implementation of standard JSON for Oberon-07, targeting OBNC 0.17.x. The public API is split into:

- `Json` — opaque immutable value tree, result codes, options, and builders.
- `JsonIO` — streaming callback readers/writers and a chunked byte buffer.
- `JsonParser` — parse a complete JSON document into `Json.Node`.
- `JsonValidator` — validate a JSON document without constructing a tree.
- `JsonEmitter` — emit an immutable tree as compact or pretty JSON.

`JsonCore` is an internal implementation module shared by the parser and validator. It is not part of the public API.

## Requirements

- OBNC 0.17.2 or newer
- `extConvert` from the OBNC extended library

## Parsing

```oberon
MODULE Demo;
IMPORT Json, JsonIO, JsonParser;

VAR
  buf: JsonIO.Buffer;
  node: Json.Node;
  err: Json.Error;
  opts: Json.Options;
  code: Json.Result;

BEGIN
  buf := JsonIO.NewBuffer();
  ASSERT(JsonIO.BufferAppendString(buf, "{\"name\":\"Ada\",\"n\":42}"));
  Json.DefaultOptions(opts);
  code := JsonParser.ParseBuffer(buf, opts, node, err);
  IF code = Json.Ok THEN
    ASSERT(Json.KindOf(Json.Get(node, "n")) = Json.KindNumber)
  END
END Demo.
```

`NIL` means that an array element or object field is absent. JSON `null` is a non-NIL node for which `Json.IsNull` returns `TRUE`.

## Building a response

```oberon
MODULE Response;
IMPORT Json, JsonIO, JsonEmitter;

VAR
  ob: Json.ObjectBuilder;
  node: Json.Node;
  out: JsonIO.Buffer;
  eopts: Json.EmitOptions;
  err: Json.Error;

BEGIN
  Json.ObjectInit(ob);
  Json.ObjectPut(ob, "ok", Json.Boolean(TRUE));
  Json.ObjectPut(ob, "message", Json.String("created"));
  node := Json.ObjectFinish(ob);
  ASSERT(node # NIL);

  out := JsonIO.NewBuffer();
  Json.DefaultEmitOptions(eopts);
  ASSERT(JsonEmitter.EmitBuffer(node, out, eopts, err) = Json.Ok)
END Response.
```

Builders reject duplicate object keys and invalid UTF-8 keys. After `ArrayFinish` or `ObjectFinish`, the returned tree is immutable; call `Init` again to start another builder.

## Streaming I/O

`JsonIO.Reader` and `JsonIO.Writer` wrap a consumer context and callback. A context extends `JsonIO.ContextDesc`:

```oberon
TYPE
  Request = POINTER TO RequestDesc;
  RequestDesc = RECORD (JsonIO.ContextDesc)
    body: JsonIO.Buffer
  END;

PROCEDURE ReadBody(ctx: JsonIO.Context; VAR data: ARRAY OF BYTE;
                   VAR count: INTEGER): Json.Result;
VAR req: Request;
BEGIN
  req := ctx(Request);
  ...
END ReadBody;
```

Callbacks must return `Json.Ok` on success and a result code on failure. For readers, a zero `count` with `Json.Ok` denotes end of input. Callbacks receive and produce arbitrary byte chunks; chunk boundaries are not significant to the JSON grammar.

## Validation and limits

`JsonValidator.Validate*` applies the same grammar, UTF-8, duplicate-key, and resource checks as the parser but does not build a node tree. The default limits are:

- nesting depth: 128
- document size: 16 MiB
- decoded string size: 4 MiB
- node count: 100000

A zero value disables the corresponding limit. `Json.Options` also applies to the parser and validator.

## Strictness

The implementation accepts RFC 8259 JSON with strict checks:

- input must be valid UTF-8;
- a byte-order mark is rejected;
- lone surrogate escapes are rejected;
- duplicate object keys are rejected;
- raw control characters in strings are rejected;
- trailing data after the single top-level value is rejected;
- only RFC 8259 whitespace is accepted;
- numbers are preserved as exact source tokens; `Json.ToInteger` and `Json.ToReal` perform checked conversions only when requested.

## Output options

`Json.EmitOptions` controls output:

- `pretty = FALSE`, `indent = 2`, `escapeNonASCII = FALSE` by default;
- `pretty = TRUE` emits indentation and newlines;
- `escapeNonASCII = TRUE` emits non-ASCII code points as `\uXXXX` escapes.

The emitter writes compact UTF-8 by default and preserves exact number tokens.

## Tests

Run the self-contained test module with:

```sh
make test
```

or directly:

```sh
obnc JsonTests.obn -o /tmp/json-tests
/tmp/json-tests
```
