# HarmonyOS 客户端

[开发环境及编译步骤](../README.md)

## Project Structure

The project is organized around these module boundaries:

- `app/`: ability entry, bootstrap wiring, route constants, top-level pages
- `core/`: browser shell, navigation, tab manager, Web runtime wrapper
- `features/`: new tab, search, shortcuts, bookmarks, history, settings, sync
- `data/`: preferences, database plan, repositories
- `services/`: sync, download, media, search, settings, and browser services
- `common/`: constants, shared models, URL utilities

The main browser shell is `entry/src/main/ets/app/pages/BrowserShellPage.ets`.

When `Cargo.lock` changes, regenerate the packaged Rust dependency notices with:

```bash
cargo install cargo-about --locked --version 0.9.1 --features cli
cargo about generate \
  --manifest-path AiraBrowser/entry/src/main/cpp/rust/aira_adblock_core/Cargo.toml \
  --config AiraBrowser/entry/src/main/cpp/rust/aira_adblock_core/about.toml \
  --target aarch64-unknown-linux-ohos \
  --locked \
  --fail \
  --output-file AiraBrowser/entry/src/main/resources/rawfile/adblock-rust-THIRD-PARTY-LICENSES.txt \
  AiraBrowser/entry/src/main/cpp/rust/aira_adblock_core/about.hbs
```

