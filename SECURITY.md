# Security Policy

## Supported versions

Security fixes are released only for the latest version of DiskWand. Before reporting
a problem, check that it still occurs in the
[latest release](https://github.com/m4nifest0-tech/DiskWand/releases/latest).

| Version | Supported |
|---|---|
| Latest release | Yes |
| Any earlier release | No |

## Reporting a vulnerability

**Do not describe the vulnerability in a public issue, pull request or discussion.**

Report it privately through GitHub:
[**Report a vulnerability**](https://github.com/m4nifest0-tech/DiskWand/security/advisories/new).

If that page is not available to you, open an
[issue](https://github.com/m4nifest0-tech/DiskWand/issues/new) that only asks for a
private contact channel, without any technical details.

Please include:

- the DiskWand version, macOS version and Mac type (Apple silicon or Intel);
- the steps to reproduce the problem, with a proof of concept if you have one;
- the impact: what an attacker could do, and what access they would need first;
- whether the problem is already public or has been reported elsewhere.

Remove personal data, such as file names or user names, from logs and screenshots.

## What to expect

DiskWand is maintained by one person, so reports are handled on a best-effort basis
with no guaranteed response time. Confirmed vulnerabilities are fixed in a new release
and noted in the [changelog](CHANGELOG.md). Please keep the details private until a fix
is available. There is no bug bounty program.

## Scope

DiskWand deletes files, can have Full Disk Access, and runs some commands with
administrator privileges. These problems are especially relevant:

- running unintended commands, or gaining administrator privileges, for example through
  a crafted file name, app bundle or launch agent;
- moving, deleting or modifying files the user did not select, for example through
  symbolic links or a file replaced between scan and cleanup;
- tampering with the temporary scripts used for privileged operations;
- exposing personal data through exported reports;
- installing an update that does not carry the EdDSA signature of the DiskWand releases;
- compromise of the build scripts or the release archive.

The following are out of scope:

- the Gatekeeper warning at first launch: releases are not signed with an Apple Developer
  ID or notarized, as explained in the [README](README.md#download);
- attacks that require an already compromised administrator account;
- vulnerabilities in macOS, Homebrew, `mas-cli` or smartmontools, which should be
  reported to their maintainers.

## Security research

Section 2 of the [license](LICENSE) allows you to test the Software and build it locally
in order to find and privately report a vulnerability. Test only on devices and data that
you own, or that you have permission to use.
