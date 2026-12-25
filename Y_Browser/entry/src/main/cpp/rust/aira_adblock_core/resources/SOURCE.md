# Brave redirect resource snapshot

- Source repository: <https://github.com/brave/adblock-rust>
- Tag: `v0.14.0`
- Commit: `c69c8156e8eaa3bdf66545127e3c1915fe7dd7a9`
- Upstream path: `data/brave/brave-resources.json`
- SHA-256: `3c4f944e8a312f8fac8966532700658161e08245c6aa2eaa55f346cb94c595ce`

The JSON is kept byte-for-byte identical to the upstream snapshot. While constructing the Rust engine, Aira adds ABP
blank-resource aliases and normalizes the AdGuard legacy `no-window-open-if, 0|1, pattern` arguments to the equivalent
Brave/uBO pattern form; it does not modify this source asset.

The upstream repository is licensed under MPL-2.0. Some resource bodies retain their own uBlock Origin GPL-3.0 notices.
The HAP includes the MPL-2.0 and GPL-3.0 texts plus a resource notice pointing to the exact source above.
