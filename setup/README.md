# setup

Install the [RemotiveCLI](https://developer.remotivelabs.com/docs/remotive-cli) with the RemotiveLabs
Toolchain Manager, as `remotive` on the `PATH` of the steps that follow.

## Which version

As with the Toolchain Manager:

1. In a workspace, the version its `remotive.yaml` pins (`tools.cli.version`): the first workspace at
   or above `working-directory`. Nothing overrides it, `cli-version` neither.
2. Elsewhere, the default: `cli-version` when given, else the latest release on a runner with no
   RemotiveCLI installed yet. A runner that has one, such as a self-hosted runner, keeps its default:
   give `cli-version` to be sure.

The action ignores
[`requires-version`](https://developer.remotivelabs.com/apis/json/workspace#requires-version): the
RemotiveCLI checks it itself when it runs. Pin a version it allows in `tools.cli.version`.

The Toolchain Manager installs RemotiveCLI 0.45.5 and later. If the version cannot be installed, the
step fails.

```yaml
# remotive.yaml
tools:
  cli:
    version: "0.49.1"
```

## RemotiveBus

RemotiveBus is not installed unless `remotivebus` is `true`. A topology whose CAN channels use
RemotiveBus, the default CAN driver, needs it; one that uses
[UDP emulation](https://developer.remotivelabs.com/docs/remotive-topology/usage/channels/can#emulation-using-udp)
does not.

```yaml
- uses: remotivelabs/remotivelabs-topology-actions/setup@<commit-sha>
  with:
    remotivebus: true
```

The action loads the CAN kernel modules RemotiveBus needs (`vcan`, `vxcan`, `can-gw`), installing
`linux-modules-extra` for the running kernel when they are missing, then installs RemotiveBus with
the Toolchain Manager: `remotivebus-version`, else the latest. It needs Linux and sudo, as on
GitHub-hosted Ubuntu runners; on macOS the step fails.

## Toolchain Manager

The action installs the latest Toolchain Manager for the runner's user, without root. Its install
script checks the Toolchain Manager, and the Toolchain Manager each RemotiveCLI, against signed
checksums.

A runner that already has the Toolchain Manager as a package (apt, dnf or Homebrew), such as a
self-hosted runner, keeps it: the action uses that one, at whatever version it is. Replacing a
package needs root, which the runner's user may not have. Update it on the runner with
`remotive toolchain update`.

## Usage

```yaml
- uses: remotivelabs/remotivelabs-topology-actions/setup@<commit-sha>
  with:
    # Exact RemotiveCLI version, the default outside a workspace. Empty: the latest release, on a runner with none yet.
    # Default: ""
    cli-version: ""
    # Where to look for remotive.yaml, at or above it.
    # Default: .
    working-directory: ""
    # true: also install RemotiveBus and load the CAN kernel modules. Linux only.
    # Default: false
    remotivebus: false
    # Exact RemotiveBus version when remotivebus is true. Empty: the latest.
    # Default: ""
    remotivebus-version: ""
```

The version that runs is the output `cli-version`.

## Example

With [`auth`](../auth/README.md) and [`build`](../build/README.md):

```yaml
- uses: remotivelabs/remotivelabs-topology-actions/setup@<commit-sha>
- uses: remotivelabs/remotivelabs-topology-actions/auth@<commit-sha>
  with:
    auth_token: ${{ secrets.MY_RL_TOKEN }}
    organization: ${{ secrets.MY_RL_ORG }}
- run: remotive topology version
```
