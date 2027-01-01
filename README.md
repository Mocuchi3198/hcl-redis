# hcl-redis

A Redis dialect written in HCL, implemented in Vlang.

Instead of writing raw Redis commands (`SET`, `HSET`, `HGET`), you write
HCL blocks with clear verbs (`create`, `assign`, `add`, `get`, `delete`).
hcl-redis translates your HCL into Redis commands and executes them.

## Why?

Because Redis commands are cryptic:

- `SET nombre "Ana"` — does it configure or save?
- `HSET persona nombre "Ana"` — what does the `H` mean?
- `HGET persona nombre` — why `H` before `GET`?

This dialect uses explicit verbs and readable blocks:

```hcl
create "nombre" {
  type  = "string"
  value = "Ana"
}

create "persona" {
  type = "hash"
  fields = {
    nombre = "Ana"
    edad   = "30"
  }
}

assign "persona" {
  fields = {
    edad = "31"
  }
}

get {
  name  = "persona"
  field = "nombre"
}

delete {
  name = "persona"
}
```
===================================

Requirements
Runtime (to run the binary)

    Vlang 0.5.3+ (tested on V 0.5.3 52b16f3).

    A running Redis server.

    A C compiler (gcc or clang) only if you rebuild the binary from source.

    Rust is NOT required. The project ships with libhcl_bridge.so
    already compiled. The Rust source is included only for transparency and
    for anyone who wants to audit or modify the HCL parser.

==================================

Build (only if you rebuild from source)

    Vlang 0.5.3+.

    A C compiler (gcc or clang).

    xiusin.vredis installed via v install xiusin.vredis.

    Rust + Cargo are optional. You only need them if you want to
    regenerate libhcl_bridge.so from the source in hcl_bridge/.
    The prebuilt .so is already included in the repository.

=================================

How it works

HCL parsing is delegated to a small Rust library built on top of
hcl-rs. That library is compiled once
into a C-compatible shared object (libhcl_bridge.so) and linked into the
V binary. At runtime, V calls into the .so, receives a JSON
representation of the HCL document, and maps it to the internal Document
struct.

HCL text ──► libhcl_bridge.so (Rust/hcl-rs) ──► JSON ──► V (parser.v)
                                                          │
                                                          ▼
                                                     types.Document
                                                          │
                                                          ▼
                                                  translator.v
                                                          │
                                                          ▼
                                                   client.v ──► Redis

The .so is about 550 KB. The Rust source lives in hcl_bridge/ for
reference. You do not need to install Rust to build or run the project
unless you want to recompile that .so yourself.

==============================

Installation
Option A — Use the prebuilt binary (recommended)

    Clone the repository:
    git clone https://github.com/youruser/hcl-redis.git
    cd hcl-redis
  
  — Install the V dependency:
    v install xiusin.vredis
  — Build the V binary. The prebuilt libhcl_bridge.so is already inside hcls_v/, so nothing else is needed:
    v -cc gcc -o hcl-redis .
  — (Optional) Make the shared library available system-wide so the binary can find it from anywhere:
    sudo cp hcls_v/libhcl_bridge.so /usr/local/lib/
    sudo ldconfig

Option B — Rebuild the Rust bridge (optional)

If you want to audit, modify, or rebuild the HCL parser:

    cd hcl_bridge
    cargo build --release
    cp target/release/libhcl_bridge.so ../hcls_v/libhcl_bridge.so
    cd ..

This requires Rust and Cargo. Everything else stays the same. After this
step you can remove Rust again; the project only needs the .so.

============================

Usage

File mode

    ./hcl-redis apply comandos.hcl 127.0.0.1:6379

Executes all blocks in the file against Redis.

REPL mode

    ./hcl-redis repl 127.0.0.1:6379

Opens an interactive interpreter. Write HCL and it runs immediately.

    hcl-redis REPL
    > create "nombre" {
      type  = "string"
      value = "Ana"
    }
    OK
    > get {
      name = "nombre"
    }
    "Ana"
    > .exit

=============================

Syntax

— create

Creates a new key. The type determines the required fields.
_________________________
Types  |  Required fields|
_________________________|
string |  value          |  
hash   |  fields         |
list   |  values         |
set    |  values         |
_________________________|

Example:

    create "nombre" {
      type  = "string"
      value = "Ana"
    }

    create "persona" {
      type = "hash"
      fields = {
        nombre = "Ana"
        edad   = "30"
      }
    }

    create "tareas" {
      type   = "list"
      values = ["buy bread", "study V"]
    }

    create "colores" {
      type   = "set"
      values = ["red", "green", "blue"]
    }

— assign

Modifies fields of an existing hash.

    assign "persona" {
      fields = {
        edad = "31"
      }
    }

— add

Appends values to an existing list or set.

    add "tareas" {
      values = ["call the doctor"]
    }

— get

Reads a value. With field, reads a field from a hash.

    get {
      name = "nombre"
    }

    get {
      name  = "persona"
      field = "edad"
    }

— delete

Removes a whole key, or a field from a hash.

    delete {
      name = "nombre"
    }

    delete {
      name  = "persona"
      field = "edad"
    }

==============================

Translation to Redis
____________________________________
hcl-redis                   | Redis|
___________________________________|
create with type = "string" |  SET
create with type = "hash"   |  HSET
create with type = "list"   |  RPUSH
create with type = "set"    |  SADD
assign with fields          |  HSET
add    with values          |  RPUSH
get    with name            |  GET
get    with name and field  |  HGET
delete with name            |  DEL
delete with name and field  |  HDEL

===============================

Project structure

hcl-redis/
├── main.v                # Entry point (CLI)
├── hcl_bridge/           # Rust source for the HCL parser (optional)
│   ├── Cargo.toml
│   └── src/lib.rs
├── hcls_v/               # V module wrapping the Rust bridge
│   ├── hcls_v.v
│   └── libhcl_bridge.so  # Prebuilt shared library (≈550 KB)
├── types/                # Structs for HCL blocks
├── parser/               # HCL → Document
├── translator/           # Document → Redis commands
├── client/               # Redis commands → server
├── repl/                 # Interactive REPL
└── examples/
    └── comandos.hcl

The hcl_bridge/ directory contains the Rust source so you can audit or rebuild the parser. It is not required to build or run the project, since the compiled libhcl_bridge.so is already included in hcls_v/.

=============================

Status

Work in progress. Currently supports:

    String, Hash, List, Set.

    File mode and REPL mode.

    Unit tests for parser, translator, client and block balancing.

Pending:

    More commands (exists, incr, lrange, smembers).

    Server mode (other programs speak HCL over TCP).

    Publishing on GitHub.