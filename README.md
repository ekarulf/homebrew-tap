# Erik's Homebrew tap

Install [Quantumcat](https://github.com/ekarulf/quantumcat) or
[Keystone](https://github.com/ekarulf/keystone):

```sh
brew install ekarulf/tap/qcat
brew install ekarulf/tap/keystone
```

If you have a running macOS Secure Enclave session started with qcat v0.0.8
or earlier, follow the [qcat helper upgrade instructions](#qcat-helper) first.
To update the packages:

```sh
brew update
brew upgrade ekarulf/tap/qcat ekarulf/tap/keystone
```

Run the upgrade command with just the package you installed if you only use one.
The formulae use checksummed releases and do not pin your installed versions.

## Requirements

- **qcat:** Linux AMD64/ARM64, or Apple Silicon with macOS 26+. Installs the
  official release binaries. No Go, Swift, or Xcode build is required.
- **keystone:** Apple Silicon macOS. Installs the official release binary.

Installation does not create identities, enroll devices, change credentials or
configuration, or start services. Hardware signing requires separate setup.

## qcat helper

The formula links `qcat`, `mosh-qcat` and `qrelay` onto `PATH`. For Mosh,
install Mosh separately and use `mosh-qcat mini` in place of `qcat mosh mini`.
To host a relay, see the [qrelay operator guide](https://github.com/ekarulf/quantumcat/tree/main/cmd/qrelay).

On macOS, the Secure Enclave helper stays in
`$(brew --prefix qcat)/libexec/qcat-se` and is found automatically in the same keg.

The [QuantumCat Mac app](https://github.com/ekarulf/quantumcat/tree/main/macos#share-the-mac-identity-with-the-cli)
is installed separately. In **This Mac**, enable **Allow qcat CLI access**.
Use `qcat --app identity show` to check the app identity. Enable **Use the
app’s peers and keys by default** to use it for new commands. Use
`qcat --app=false` for a standalone command.

The formula installs third-party notices at
`$(brew --prefix qcat)/share/doc/qcat/ThirdPartyNotices.txt`.

Secure Enclave sessions started with qcat v0.0.9 or later keep their copy of
the packaged helper across upgrades and cleanup. Restart a session when you
want it to use the new version.

Sessions started with v0.0.8 or earlier still need their original keg to
renew. To keep them running during the upgrade, use:

```sh
HOMEBREW_NO_INSTALL_CLEANUP=1 brew upgrade ekarulf/tap/qcat
```

Keep the old keg until those clients and services have exited or restarted
with the new version. Homebrew can also run cleanup during other installs and
upgrades.

Helpers must be owned by root or the current user and must not be group- or
world-writable. Symlinks and directories are checked too. Unprivileged qcat trusts
group-writable ancestors shared with its own executable, including Homebrew's
installation group, but rejects helper-only writable directories. These are
POSIX ownership/mode checks, not ACL checks.

Set-ID use is rejected. Root ignores helper environment overrides and requires a
separate root-owned installation; do not use `sudo qcat` with a user-owned
Homebrew helper. Private-data checks remain stricter. See the
[upstream installation guide](https://github.com/ekarulf/quantumcat#install)
for details.

## Keystone consumers

For AWS `credential_process`, use the stable opt path. On a standard Apple Silicon
installation:

```ini
credential_process = /opt/homebrew/opt/keystone/bin/keystone credential-process --profile YOUR_PROFILE
```

Use `brew --prefix keystone` for a custom prefix. Keep configuration, identities,
and token caches outside the Cellar.

The v0.1.4 Google consumer adapter does not accept normal Homebrew symlink and
group-writable layouts. Keep its existing trusted executable path until using a
reviewed Homebrew-aware adapter. Do not bypass permission checks or change
Homebrew directory permissions to work around this.

## Checks

```sh
brew audit --strict ekarulf/tap/qcat ekarulf/tap/keystone
brew test ekarulf/tap/qcat
brew test ekarulf/tap/keystone
```

CI installs and tests qcat on Apple Silicon macOS and Linux AMD64/ARM64, verifies
that the installed binaries match the release archives, and tests Keystone on
Apple Silicon macOS. qcat helper-layout tests use a fake protocol helper. Hardware
identity and cloud end-to-end tests are not run.
