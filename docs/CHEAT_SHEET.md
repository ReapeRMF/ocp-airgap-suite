# Operator Cheat Sheet

One-page quick reference for the air-gapped OpenShift bare-metal pipeline. Example values use `edge.example.internal` and `192.0.2.10` (RFC 5737); replace them with your site's values.

Full guide: [Field Handbook](https://github.com/ReapeRMF/ocp-airgap/blob/main/docs/FIELD_HANDBOOK.md)

## Get the files

```sh
git clone --recurse-submodules https://github.com/ReapeRMF/ocp-airgap-suite.git   # with Git
git submodule update --init --recursive                                        # if already cloned
./fetch-all.sh                                                                 # without Git: all five
./fetch-all.sh --dry-run                                                       # preview
./fetch-all.sh ocp-airgap                                                      # one component
```

## Pipeline

```text
Bastion Media -> PXE Hardware Discovery -> Web UI (:3003) -> OpenShift Cluster
```

| Step | Do this | Done when |
| --- | --- | --- |
| 1. Bastion | Boot the bastion from the prepared USB drive and wait for first boot | Login screen appears and `/var/lib/edge-configure.done` exists |
| 2. Health | Open the web UI and check services | UI loads; health checks below return OK |
| 3. Discover | Power on target servers and PXE boot them | Servers appear on **Discovered Nodes** (2 to 5 minutes) |
| 4. Install | Assign roles, disks, NICs; **Generate Ansible Files**; start install | UI reports **Succeeded** (usually 35 to 60 minutes) |

## URLs

| What | URL |
| --- | --- |
| Web UI | `https://edge.example.internal:3003` (or `https://192.0.2.10:3003`) |
| Hardware collector health | `http://edge.example.internal:5000/healthz` |
| Discovery ISO (virtual media or USB) | `http://edge.example.internal:8080/pub/discovery/hw-discovery.iso` |
| Cockpit (optional) | `https://edge.example.internal:9090` |
| SSH (optional) | `ssh ocpadmin@192.0.2.10` |

## Ports

| Port | Protocol | Service |
| --- | --- | --- |
| `3003` | TCP/HTTPS | Web UI (`ocp-metal-ui`) |
| `5000` | TCP/HTTP | Hardware collector (receives discovery reports) |
| `8080` | TCP/HTTP | Bastion HTTP: offline repos, discovery ISO, published install ISO |
| `9090` | TCP/HTTPS | Cockpit (optional) |
| `22` | TCP | SSH |
| `69` | UDP | TFTP (PXE boot files) |
| `67` / `68` | UDP | DHCP server / client (PXE) |
| `53` | TCP/UDP | DNS |
| `5432` | TCP | PostgreSQL (UI database; the `bootc` bastion prototype uses `127.0.0.1:5433`) |

## Health checks (on the bastion console)

```sh
# Web UI health (expect HTTP 200 / ok)
curl --fail --cacert /var/lib/ocp-metal-ui/tls/tls.crt https://127.0.0.1:3003/api/v1/health

# Hardware collector health (expect HTTP 200 / ok)
curl --fail http://127.0.0.1:5000/healthz

# One-command read-only pipeline status
ANSIBLE_CONFIG=/var/lib/edge-ansible/ansible.cfg \
ansible-playbook -c local -i /var/lib/edge-ansible/hosts.yml \
  /var/lib/edge-ansible/playbooks/pipeline_status.yml
```

## No working iLO?

Leave the BMC fields blank. Discover by PXE (or the discovery ISO on USB). For the install, boot each node yourself over PXE/iPXE, or from a USB stick written from `agent.x86_64.iso`. See the [no-iLO card](https://github.com/ReapeRMF/ocp-airgap/blob/main/docs/FIELD_HANDBOOK.md#no-working-ilo--idrac-manual--pxe-only-path).

## If you see X, do Y

| If you see... | Do this |
| --- | --- |
| Browser: "Your connection is not private" | Expected for the local certificate. Check the address is your bastion, then **Advanced** > **Proceed**. |
| Server does not PXE boot (old OS or "No bootable device") | Use the one-time boot key (`F11`/`F12`), choose **IPv4 Network / PXE**. Check link lights and cabling. Otherwise use the discovery ISO by virtual media or USB. |
| Server boots discovery but never appears in the UI | Wait 30 s and click **Refresh**. Run `curl --fail http://127.0.0.1:5000/healthz`; if it fails, `sudo systemctl restart hw-interrogator.service`. Check VLAN and that ports `5000`/`8080` are not blocked. |
| Server shows the wrong NIC or VLAN | Pick the active interface in the **NIC** dropdown, or move the cable and rediscover. Ask networking to check the switch port VLAN. |
| Bastion first boot did not finish | Reboot once (setup retries). Then `systemctl status edge-configure.service`. |
| UI (`:3003`) or collector (`:5000`) stops responding | Re-run the health checks above, then check the service status on the bastion console. |
| "HTTP 409 / Already Enrolled" | The node is probably already listed. To rediscover, delete the old entry in the UI and reboot the server into discovery. |
| Server has no serial number | Check the SMBIOS serial in BIOS/UEFI, use the BMC/Redfish pull, or create a named placeholder host and link it. |
| `./fetch-all.sh` says "Skipping ... already exists" | The folder is already there. Add `--force` to replace it. |
| Component folders are empty after Download ZIP | Expected: ZIP downloads skip submodules. Run `./fetch-all.sh` or `git submodule update --init --recursive`. |

More cards: [Field Handbook, recovery cards](https://github.com/ReapeRMF/ocp-airgap/blob/main/docs/FIELD_HANDBOOK.md#if-you-see-x-do-y-recovery-cards).
