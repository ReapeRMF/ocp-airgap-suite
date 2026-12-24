# Architecture: How the Five Repos Fit Together

The air-gapped OpenShift bare-metal pipeline is split into five repositories. Each one has a single job and can be used on its own. This umbrella repository only pins and groups them.

## Big picture

```text
  +---------------------------+      +------------------------+      +---------------------+      +-------------------+
  | Bastion Media             | ---> | PXE Hardware Discovery | ---> | Web UI (:3003)      | ---> | OpenShift Cluster |
  | btb-public (kickstart)    |      | ocp-airgap             |      | ocp-metal-ui        |      | Agent-based       |
  | ocp-bastion-bootc (bootc) |      |                        |      | + PostgreSQL        |      | install, offline  |
  +---------------------------+      +------------------------+      +---------------------+      +-------------------+
                                                  ^
                                                  |
                                   ocp-virtual-metal-lab (virtual servers
                                   for testing without physical hardware)
```

## Data flow

```text
PXE discovery  ->  hardware-report-1.0 JSON  ->  ocp-metal-ui PostgreSQL  ->  Agent-based OpenShift install
```

1. **PXE discovery (`ocp-airgap`).** The bastion offers DHCP, TFTP, and iPXE. A target server network-boots the discovery image (a RAM-only inspection image based on the Ironic Python Agent) and inspects its own hardware.
2. **`hardware-report-1.0` JSON schema.** The discovery image sends its findings to the hardware collector (`hw_collector`, port `5000`). Reports follow the versioned `hardware-report-1.0` JSON schema (`roles/hw_collector/files/schemas/hardware-report-1.0.schema.json` in `ocp-airgap`), which gives every report the same identity, inventory, and provenance fields.
3. **`ocp-metal-ui` PostgreSQL.** The collector forwards reports to the web UI, which stores them in PostgreSQL. PostgreSQL is the single source of truth for discovered nodes, the cluster blueprint, node assignments, and install job state. The operator reviews the hardware in the browser, links each server (by serial number) to a cluster node name, picks the install disk and NIC, and clicks **Generate Ansible Files**. That writes inventory and variables into the bastion workspace; it does not start the install.
4. **Agent-based OpenShift install.** The install runner on the bastion builds the Agent-based installer image (`agent.x86_64.iso`) from the reviewed files and installs OpenShift offline from the bastion's local registry.

If a server cannot PXE boot but has a working BMC, the UI can also pull its inventory directly over Redfish (**BMC Profiles**), or the discovery ISO can be mounted as virtual media.

## Two install paths: both work

| | Working iLO/iDRAC (Redfish) | No working or missing iLO |
| --- | --- | --- |
| Discovery | PXE, or Redfish pull / virtual media ISO from the BMC | PXE (power on and choose network boot), or the discovery ISO written to USB |
| BMC fields in the UI | Fill in BMC address and credentials | Leave blank; missing BMC details show as "Not reported" |
| Booting for install | Automatic, through Redfish virtual media | Manual: PXE/iPXE boot of the Agent installer files, or a USB stick written from `agent.x86_64.iso` |

Details: [Field Handbook, No Working iLO / iDRAC?](https://github.com/ReapeRMF/ocp-airgap/blob/main/docs/FIELD_HANDBOOK.md#no-working-ilo--idrac-manual--pxe-only-path).

## Repository boundaries

| Repository | Responsible for | Not responsible for |
| --- | --- | --- |
| [`btb-public`](https://github.com/ReapeRMF/btb-public) | Building the offline kickstart USB drive and the bastion's first-boot setup; staging media, images, and site overlays | Discovering hardware or driving the UI |
| [`ocp-airgap`](https://github.com/ReapeRMF/ocp-airgap) | PXE/iPXE discovery, the discovery image, the hardware collector, the `hardware-report-1.0` schema, preflight and pipeline status (`reapermf.ocp_discovery`), and the Field Handbook. Pinned here to `main` at `242ca93`, which is `v1.0.0` plus the cross-repo docs links and a credential-hygiene fix. | Storing operator choices (that is the UI database) |
| [`ocp-metal-ui`](https://github.com/ReapeRMF/ocp-metal-ui) | The web UI on `:3003`, PostgreSQL storage, review and generation of Ansible files, optional install button | Running Ansible or the install itself |
| [`ocp-bastion-bootc`](https://github.com/ReapeRMF/ocp-bastion-bootc) | An alternative bastion as an immutable `bootc` image with Podman Quadlets (prototype, not yet built or booted) | Replacing the discovery or UI code; it packages them |
| [`ocp-virtual-metal-lab`](https://github.com/ReapeRMF/ocp-virtual-metal-lab) | Virtual bare-metal nodes on KVM/libvirt with a `sushy-tools` Redfish BMC, for lab testing (prototype, not yet booted on KVM) | Production installs |

## Contracts between the pieces

- **Report format:** discovery and the collector agree on `hardware-report-1.0`. Anything that produces or consumes hardware reports should follow that schema.
- **Database:** only `ocp-metal-ui` holds database credentials. In the `bootc` bastion the UI database listens on `127.0.0.1:5433`.
- **Workspace:** the UI writes reviewed files into a shared workspace; the install runner reads them and reports status back.
- **Site values:** site-specific networks, names, and secrets live outside the repositories, in your own site directory or on the bastion.

See also [START_HERE.md](START_HERE.md) and [CHEAT_SHEET.md](CHEAT_SHEET.md).
