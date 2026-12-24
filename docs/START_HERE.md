# Start Here

You just landed on the one-URL repository for the air-gapped OpenShift bare-metal pipeline. This page explains, in plain words, how to get the files, what you need to bring, and which path to follow.

## What this is

A set of tools that takes you from **one prepared bastion machine** to a **running OpenShift cluster on bare-metal servers**, completely offline. The bastion is the helper computer that serves boot files, stores the container images, collects hardware reports, and hosts the web UI.

```text
Bastion Media -> PXE Hardware Discovery -> Web UI (:3003) -> OpenShift Cluster
```

## Step 1: Get the files

**With Git:**

```sh
git clone --recurse-submodules https://github.com/ReapeRMF/ocp-airgap-suite.git
cd ocp-airgap-suite
```

If you already cloned without that option, run `git submodule update --init --recursive`.

**Without Git:** GitHub's **Download ZIP** leaves the component folders empty. Use the helper script instead:

```sh
chmod +x fetch-all.sh
./fetch-all.sh            # downloads all five components
./fetch-all.sh --dry-run  # preview only
```

Either way you end up with five folders: `btb-public/`, `ocp-airgap/`, `ocp-metal-ui/`, `ocp-bastion-bootc/`, and `ocp-virtual-metal-lab/`.

## Step 2: Gather what you need

| Item | Needed? | Notes |
| --- | --- | --- |
| Red Hat pull secret | Yes | Download it from the Red Hat console with your own subscription. Keep it private; never commit it. |
| Red Hat media and OpenShift images | Yes | The RHEL DVD ISO, OpenShift installer/client, and RHCOS images, or an offline mirror (imageset) of them. The repos ship none of these. |
| A bastion machine | Yes | One server or workstation (about 4+ CPU cores, 16+ GB RAM, enough disk for the images). |
| Target servers | Yes, unless testing in the lab | The physical servers that become the cluster. |
| Network switch and cables | Yes | An isolated network connecting the bastion, the servers, and your laptop. |
| iLO / iDRAC (BMC) access | **Optional** | Convenient for automatic booting. If it is missing or broken, PXE/iPXE or a USB stick works instead. |
| Operator laptop with a browser | Yes | To open the web UI at `https://<bastion>:3003`. |

The repositories contain only code, scripts, and docs, plus fake example values (for example `192.0.2.10` and `example.internal`). Replace the examples with your own site values.

## Step 3: Pick your path

### Path A: Kickstart bastion (`btb-public`)

The main, field-tested route. `btb-public` builds a bootable USB install drive. Boot the bastion from it and it installs itself, including the discovery services and the web UI.

1. Open `btb-public/README.md` and follow **New to Git or Linux? Start here**.
2. Copy `site-example/` to your own site folder and fill in your values, pull secret, and media.
3. Build the drive, then follow the [Field Handbook](https://github.com/ReapeRMF/ocp-airgap/blob/main/docs/FIELD_HANDBOOK.md) Steps 1 to 4 on site.

### Path B: Image Mode `bootc` bastion (`ocp-bastion-bootc`)

An alternative bastion built as an immutable container image (Image Mode for RHEL) with Podman Quadlets for its services. It is a **prototype that has not been built or booted yet**, so use Path A for real installs today. See `ocp-bastion-bootc/README.md`.

### Path C: Testing without physical hardware (`ocp-virtual-metal-lab`)

Creates three virtual bare-metal servers with QEMU/KVM and libvirt, plus a virtual Redfish BMC (`sushy-tools`), on one Linux host. Use it to try PXE discovery and the UI without real servers. It is a prototype that has not been booted on a real KVM host yet.

```sh
cd ocp-virtual-metal-lab
make check    # list requirements
make render   # write lab files only
make up       # start the lab network, VMs, and virtual BMC
```

## Step 4: Discover and install

Whichever bastion you use, the rest is the same:

1. Power on the target servers and let them network-boot (PXE). They report their hardware automatically.
2. Open the web UI at `https://<bastion>:3003`, assign each server a role, disk, and network card, and click **Generate Ansible Files**.
3. Start the OpenShift install.
   - **Working iLO/iDRAC:** enter the BMC details, and the servers are booted for you through Redfish virtual media.
   - **No working iLO/iDRAC:** leave the BMC fields blank and boot each server yourself over PXE/iPXE or from a USB stick written from `agent.x86_64.iso`.

Full step-by-step instructions: [Field Handbook](https://github.com/ReapeRMF/ocp-airgap/blob/main/docs/FIELD_HANDBOOK.md).

## Where to go next

- [ARCHITECTURE.md](ARCHITECTURE.md): how the five repos fit together.
- [CHEAT_SHEET.md](CHEAT_SHEET.md): commands, ports, and quick fixes.
