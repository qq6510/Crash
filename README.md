# ShellCrash Mihomo-only

This branch contains a reduced ShellCrash runtime that uses Mihomo and a user-managed YAML configuration only.

## Requirements

- A Linux, OpenWrt, or compatible shell environment
- Mihomo, or `CrashCore`/`CrashCore.tar.gz`
- Root access for transparent proxy firewall setup

## Configuration

Place the Mihomo configuration at:

```text
yamls/config.yaml
```

The file is passed to Mihomo without subscription conversion or script-side rewriting.

## Commands

```text
crash start
crash stop
crash restart
crash status
crash validate
crash debug
```

Legacy subscription import, bundled rule sets, Geo database downloads, and Clash/Sing-box core switching are not part of this edition.
