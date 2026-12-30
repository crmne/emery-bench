# Task: `kvstore` (Crash-Safe Append-Only WAL Key-Value Store)

Build a persistent command-line key-value store backed by an append-only Write-Ahead Log (WAL) file that recovers cleanly from partial or corrupted trailing writes.

## CLI Interface

```text
<program> <wal-file-path> <commands-file-path>
```

The program opens (or creates if missing) `<wal-file-path>`, replays all valid records from it into memory, then executes each non-blank, non-comment (`#...`) line in `<commands-file-path>` in order, persisting mutations to `<wal-file-path>`.

If fewer than 2 arguments are given or `<commands-file-path>` cannot be read, print a non-empty error to stderr and exit non-zero.

## WAL Format & Crash Recovery

Each WAL line has the format:
```text
<fnv1a_16hex>|<payload>
```
where `<fnv1a_16hex>` is the lowercase 16-character hexadecimal 64-bit FNV-1a hash of the UTF-8 bytes of `<payload>`:
- Offset basis: `0xcbf29ce484222325` (`14695981039346656037`)
- Prime: `0x00000100000001b3` (`1099511628211`)
- For each byte `b` in `<payload>`: `hash = ((hash ^ b) * prime) mod 2^64`

Payloads:
- `P|<key>|<value>` (set `<key>` to `<value>`)
- `D|<key>` (delete `<key>`)

During startup replay of `<wal-file-path>`:
- Process lines sequentially.
- If a line has an invalid format, bad hex, or mismatched checksum (e.g. from a crash mid-write), **stop replaying at the first corrupted line** and ignore that line and anything after it (and truncate the WAL file to the valid prefix before appending new writes).

## Commands (`<commands-file-path>`)

Keys and values are non-empty UTF-8 strings without spaces, tabs, newlines, or `|`.

- `PUT <key> <value>`: Append `P|<key>|<value>` to the WAL, update in-memory state. Print `OK`.
- `GET <key>`: Print `<value>` if present, otherwise `NOT_FOUND`.
- `DEL <key>`: Append `D|<key>` to the WAL and remove `<key>` if present. Print `DELETED` if the key existed, otherwise `NOT_FOUND`.
- `COUNT`: Print the number of live keys as a decimal integer.
- `COMPACT`: Rewrite `<wal-file-path>` cleanly (atomically or via truncate+write) with only the currently live keys sorted lexicographically by `<key>` (`P|<key>|<value>`), each with its valid FNV-1a checksum. Print `COMPACTED <live_count>`.

Print nothing to stderr on valid runs and exit with status 0.

## Public Example

Given `cmds.txt` on a fresh `store.wal`:
```text
PUT alpha 100
PUT beta 200
GET alpha
DEL alpha
GET alpha
COUNT
COMPACT
```

Expected stdout:
```text
OK
OK
100
DELETED
NOT_FOUND
1
COMPACTED 1
```
