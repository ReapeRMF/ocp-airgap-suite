# ocp-airgap-suite: One URL for Everything

One repository that brings together the whole **air-gapped OpenShift bare-metal pipeline**: build an offline bastion, discover your servers over PXE, review them in a web UI, and install OpenShift with no internet connection.

This repo holds no code of its own. It links the five pipeline repositories as Git submodules, so you can grab everything from one URL while each piece stays independently usable.

> **Start here if you are new:** read [docs/START_HERE.md](docs/START_HERE.md), a zero-jargon walkthrough. Then keep the [docs/CHEAT_SHEET.md](docs/CHEAT_SHEET.md) handy, and see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the pieces fit together.

## Get everything

### With Git

```sh
git clone --recurse-submodules https://github.com/ReapeRMF/ocp-airgap-suite.git
cd ocp-airgap-suite
```

Already cloned without `--recurse-submodules`? Fill in the component folders with:

```sh
git submodule update --init --recursive
```

### Without Git

GitHub's **Download ZIP** button leaves the submodule folders **empty**, so use the included `fetch-all.sh` instead. It downloads the same pinned versions as plain `.tar.gz` files using only `curl` and `tar`.

1. Download `fetch-all.sh` from this repository (open the file, click **Download raw file**), or download this repository's ZIP and unzip it to get `fetch-all.sh`.
2. Run it:

```sh
chmod +x fetch-all.sh
./fetch-all.sh                 # fetch all five components into ./
./fetch-all.sh --dry-run       # show what would be downloaded, change nothing
./fetch-all.sh ocp-airgap      # fetch just one component
```

Other options: `--dest <dir>` chooses where the folders go (default `.`), and `--force` replaces a component folder that already exists. Run `./fetch-all.sh --help` for details. Existing non-empty folders are skipped unless you pass `--force`.

## The pipeline at a glance

```text
Bastion Media                     PXE Hardware Discovery      Web UI (:3003)            OpenShift Cluster
(btb-public / ocp-bastion-bootc)  (ocp-airgap)                (ocp-metal-ui)            (installed offline)
        |                                |                          |                          |
        +------------------------------->+------------------------->+------------------------->+
```

```mermaid
flowchart LR
    A["Bastion Media<br/>(btb-public / ocp-bastion-bootc)"] --> B["PXE Hardware Discovery<br/>(ocp-airgap)"]
    B --> C["Web UI :3003<br/>(ocp-metal-ui)"]
    C --> D["OpenShift Cluster"]
```

New to Git or Linux? The beginner [Field Handbook](https://github.com/ReapeRMF/ocp-airgap/blob/main/docs/FIELD_HANDBOOK.md) walks through the whole process on site, one step at a time.

**Both boot paths work.** With working iLO/iDRAC BMCs, the install can boot the servers through Redfish virtual media. With no working or missing iLO, leave the BMC fields blank and boot the servers yourself over PXE/iPXE or from a USB stick written from `agent.x86_64.iso`.

## The five repositories (each works standalone)

| Repository | Its one job | Pinned here at |
| --- | --- | --- |
| [ReapeRMF/btb-public](https://github.com/ReapeRMF/btb-public) | Kickstart bastion: builds the offline USB install drive that turns one machine into the bastion | `6018337` (main) |
| [ReapeRMF/ocp-airgap](https://github.com/ReapeRMF/ocp-airgap) | PXE hardware discovery, hardware collector, preflight/status (`reapermf.ocp_discovery`), and the [Field Handbook](https://github.com/ReapeRMF/ocp-airgap/blob/242ca93210362bc10c4858be98549be1b2b0c22d/docs/FIELD_HANDBOOK.md) | `242ca93` (main, after `v1.0.0`) |
| [ReapeRMF/ocp-metal-ui](https://github.com/ReapeRMF/ocp-metal-ui) | Web UI on `:3003` with PostgreSQL as the single source of truth for discovered hardware and install jobs | `aa79617` (main) |
| [ReapeRMF/ocp-bastion-bootc](https://github.com/ReapeRMF/ocp-bastion-bootc) | Image Mode (`bootc`) bastion prototype: an alternative way to build the bastion | `e9e409f` (main) |
| [ReapeRMF/ocp-virtual-metal-lab](https://github.com/ReapeRMF/ocp-virtual-metal-lab) | Virtual bare-metal lab for KVM/libvirt testing without physical servers | `0e65900` (main) |

Each component folder is pinned to the exact commit above. The `ocp-airgap` pin is `main` just after the `v1.0.0` release: the same `v1.0.0` code plus the cross-repo docs links and a credential-hygiene fix. `fetch-all.sh` downloads the same pins. To get a newer version of one piece, clone that repository directly from its link.

## Guides

- [docs/START_HERE.md](docs/START_HERE.md): zero-jargon walkthrough, prerequisites, and which path to follow.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): how all five repos fit together, the data flow, and both install paths.
- [docs/CHEAT_SHEET.md](docs/CHEAT_SHEET.md): one-page operator quick reference with commands, ports, and recovery tips.

## What you bring yourself

These repositories contain **no binaries, ISOs, RPMs, or container images**, and no real site secrets. You supply your own Red Hat pull secret, Red Hat media and OpenShift images (or a mirror of them), and your site's network values.

## License

This umbrella repository is licensed under [MIT-0](LICENSE) (MIT No Attribution). Each component repository keeps its own license; see the `LICENSE` file inside each one.
