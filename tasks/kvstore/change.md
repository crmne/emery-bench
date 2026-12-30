# Phase 2 Change Request: Logical-Clock TTLs and Prefix Scan

Extend your `kvstore` with logical-time expiration and prefix scanning:

1. **Logical clock**:
   - Starts at `now = 0` at the beginning of each invocation (and is updated by `TIME <ms>`).
   - Command `TIME <ms>` (non-negative 64-bit integer): sets the current logical time to `<ms>`. Prints nothing.
2. **Expiring writes**:
   - Command `PUTEX <key> <ttl_ms> <value>`: sets `<key>` to `<value>` with expiration timestamp `expires_at = now + ttl_ms` (where `ttl_ms >= 1`).
   - Persists in the WAL as `E|<key>|<expires_at>|<value>` (with its FNV-1a checksum).
   - A key with `expires_at` is considered **expired** whenever `now >= expires_at`.
   - `GET`, `DEL`, `COUNT`, `COMPACT`, and `SCAN` must all treat expired keys as non-existent (`COMPACT` must omit expired keys, and preserve `E|<key>|<expires_at>|<value>` for live expiring keys and `P|<key>|<value>` for non-expiring keys).
   - Plain `PUT <key> <value>` clears any previous TTL on `<key>`.
3. **Prefix scan**:
   - Command `SCAN <prefix>`: prints all live (non-expired) keys starting with `<prefix>`, sorted lexicographically by `<key>`, as `<key>=<value>` separated by a single space on one line; if none match, print `EMPTY`.

Keep all Phase 1 commands and WAL crash recovery working identically.
