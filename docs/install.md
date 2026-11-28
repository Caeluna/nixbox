# 📦 Installation Guide

[← Back to README](../README.md)

## Contents

- [Choose a procedure](#choose-a-procedure)
- [Disk layout](#disk-layout)
- [Before you begin](#before-you-begin)
- [Live installer disk space](#live-installer-disk-space)
- [A. Remote install](#a-remote-install)
- [B. USB install](#b-usb-install)
- [C. Reinstall and keep data](#c-reinstall-and-keep-data)
- [Troubleshooting](#troubleshooting)

## Choose a procedure

> [!WARNING]
> These procedures have not yet been tested with this repository. Try them on a disposable VM first and keep backups.

| Scenario | Procedure | Disk data |
|---|---|---|
| Fresh install of `trudy` | [A](#a-remote-install) | **Erased** |
| Fresh install of `ws` or `ms` | [B](#b-usb-install) | **Erased** |
| Reinstall a disko-installed host | [C](#c-reinstall-and-keep-data) | Keeps `@home`, `@vms`, `@swap` and the ESP |

## Disk layout

The [`disko-btrfs`](../modules/disko.nix) module creates a GPT disk with a 1 GiB ESP at `/boot`. The remaining space is Btrfs:

| Subvolume | Mount point | On reinstall (C) |
|---|---|---|
| `@` | `/` | Recreated |
| `@nix` | `/nix` | Recreated |
| `@home` | `/home` | Kept |
| `@vms` | `/var/lib/libvirt/images` | Kept |
| `@swap` | `/swap` | Kept |

- Keep `disko-btrfs` imported after installation: it generates `fileSystems`.
- `nixos-rebuild` does not repartition. Changing the layout in Nix does not change the disk.
- Procedure C requires unchanged disk and partition names, which determine the partition labels.

## Before you begin

- [ ] Back up your data to another disk or machine.
- [ ] Back up `~/.ssh/id_ed25519`, which decrypts the secrets.
- [ ] Shut down VMs, then back up their images and definitions (`virsh dumpxml`).
- [ ] Commit and push local changes.
- [ ] Evaluate the target host without errors (see [Usage](../README.md#-usage)). For B, evaluate after step 5.

## Live installer disk space

The live USB keeps new store paths in RAM, in `/nix/.rw-store`, usually capped at half of the memory. A large desktop system such as `ws` or `ms` can fill it (`No space left on device`).

If the disko step itself runs out of space before `/mnt` exists, first run `mount -o remount,size=75% /nix/.rw-store`.

After the target disk is **mounted at `/mnt`**, run this as root before `nixos-install`. It adds temporary swap on the target disk, raises the cap and moves build files to the disk:

```bash
rm -f /mnt/swap/install-swap
btrfs filesystem mkswapfile --size 16G /mnt/swap/install-swap
swapon /mnt/swap/install-swap

mount -o remount,size=24G /nix/.rw-store
df -h /nix/.rw-store

mkdir -p /mnt/install-tmp
export TMPDIR=/mnt/install-tmp
```

Then install with the binary caches enabled. Otherwise Umbriel and Noctalia may be compiled from source, which needs far more space and time:

```bash
nixos-install --flake .#<host> \
  --option extra-substituters "https://noctalia.cachix.org https://umbriel.cachix.org" \
  --option extra-trusted-public-keys "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4= umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
```

When it finishes, remove the temporary files:

```bash
unset TMPDIR
rm -rf /mnt/install-tmp
swapoff /mnt/swap/install-swap && rm /mnt/swap/install-swap
```

If `swapoff` fails because memory is still in use, reboot first and delete `/swap/install-swap` from the installed system.

## A. Remote install

Installs `trudy` with [nixos-anywhere](https://github.com/nix-community/nixos-anywhere).

**Requirements**

- An Ampere A1 (aarch64) VM with UEFI boot and at least 1.5 GB of RAM
- SSH key access as `ubuntu`, with passwordless sudo
- Access to the OCI serial console for recovery

On the VM, check that the target disk matches `disko.devices.disk.main.device`:

```bash
lsblk
[ -d /sys/firmware/efi ] && echo UEFI
```

> [!CAUTION]
> This erases the entire target disk.

From the repository directory on your own machine:

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#trudy \
  --target-host ubuntu@<ip> \
  -i ~/.ssh/id_ed25519 \
  --build-on remote \
  --generate-hardware-config nixos-generate-config ./hosts/trudy/hardware-configuration.nix
```

If kexec fails because of the architecture, pass an aarch64 image with `--kexec`.

Afterwards:

```bash
ssh-keygen -R <ip>
ssh -t root@<ip> passwd neo
git add hosts/trudy/hardware-configuration.nix
git commit -m "trudy: add hardware configuration"
```

## B. USB install

> [!CAUTION]
> This erases the entire target disk, including any other operating system on it.

1. Boot the NixOS installer in UEFI mode, connect to the network and open a root shell (`sudo -i`).
2. Clone the repository, switching branches if needed:

   ```bash
   nix-shell -p git
   git clone https://github.com/Caeluna/nixbox.git
   cd nixbox
   ```

3. Identify the target disk:

   ```bash
   lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,MOUNTPOINTS
   ls -l /dev/disk/by-id/
   ```

4. In `hosts/<host>/configuration.nix`, add `modules.nixos.disko-btrfs` to `imports`, then add:

   ```nix
   disko.devices.disk.main.device = "/dev/disk/by-id/<disk>";
   ```

5. Regenerate the hardware configuration without filesystems, so it does not conflict with disko:

   ```bash
   nixos-generate-config --no-filesystems --show-hardware-config \
     > hosts/<host>/hardware-configuration.nix
   ```

6. Partition, format and mount:

   ```bash
   nix --extra-experimental-features 'nix-command flakes' \
     run github:nix-community/disko -- --mode destroy,format,mount --flake .#<host>
   findmnt -R /mnt
   ```

7. Follow [Live installer disk space](#live-installer-disk-space) to prepare, install and clean up. Then set the user password:

   ```bash
   nixos-enter --root /mnt -c 'passwd neo'
   ```

8. Copy the modified repository to the new system **before rebooting**:

   ```bash
   cp -a . /mnt/home/neo/nixbox
   nixos-enter --root /mnt -c 'chown -R neo:users /home/neo/nixbox'
   reboot
   ```

9. Restore `~/.ssh/id_ed25519` (mode `600`) and your data, run `sudo nixos-rebuild switch --flake ~/nixbox#<host>`, then commit and push.

## C. Reinstall and keep data

Only for hosts **already installed with `disko-btrfs` and all the subvolumes above**.

> [!CAUTION]
> You must use disko's `mount` mode. The nixos-anywhere default erases the whole disk.

Data in `@` and `@nix` is lost, including `/etc`, most of `/var`, SSH host keys and passwords set with `passwd`.

### 1. Boot into the installer

For `ws` and `ms`, boot the NixOS USB installer and open a root shell. For `trudy`, run this from your own machine, then `ssh root@<ip>`:

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#trudy --target-host root@<ip> --phases kexec
```

### 2. Recreate `@` and `@nix`

In the installer:

```bash
lsblk -o NAME,SIZE,FSTYPE,PARTLABEL,MOUNTPOINTS
mkdir -p /tmp/top
mount -o subvolid=5 /dev/disk/by-partlabel/disk-main-root /tmp/top
btrfs subvolume list /tmp/top
```

Confirm that this is the right disk. The next command also deletes any subvolume nested inside `@` or `@nix`.

```bash
for s in @ @nix; do
  btrfs subvolume delete --recursive "/tmp/top/$s" &&
  btrfs subvolume create "/tmp/top/$s" || break
done

btrfs subvolume list /tmp/top
umount /tmp/top
```

Stop if any command fails.

### 3a. Reinstall `trudy`

From your own machine:

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#trudy --target-host root@<ip> \
  --phases disko,install,reboot \
  --disko-mode mount \
  --build-on remote \
  --generate-hardware-config nixos-generate-config ./hosts/trudy/hardware-configuration.nix
```

Then run `ssh-keygen -R <ip>` and set the password with `ssh -t root@<ip> passwd neo`. Commit the hardware configuration if it changed.

### 3b. Reinstall `ws` or `ms`

In the USB installer, using a branch that contains the host's disko configuration:

```bash
nix-shell -p git
git clone https://github.com/Caeluna/nixbox.git && cd nixbox

nix --extra-experimental-features 'nix-command flakes' \
  run github:nix-community/disko -- --mode mount --flake .#<host>
findmnt -R /mnt   # check /, /boot, /home, /nix, /swap and VM images

nixos-generate-config --no-filesystems --root /mnt \
  --show-hardware-config > hosts/<host>/hardware-configuration.nix
```

Next, follow [Live installer disk space](#live-installer-disk-space) to prepare, install and clean up. Then:

```bash
nixos-enter --root /mnt -c 'passwd neo'
reboot
```

The existing `~/nixbox` is kept. Update it after booting, and commit the new hardware configuration if it differs.

## Troubleshooting

| Symptom | What to check |
|---|---|
| `No space left on device` during installation | See [Live installer disk space](#live-installer-disk-space); use `df -h` to find the full filesystem |
| Conflicting `fileSystems` definitions | On disko hosts, `hardware-configuration.nix` must not declare filesystems |
| `disk-main-*` not found | The disk was not created with this layout. Stop; do not try `format` mode |
| No SSH after reboot | OCI serial console, IP address and security list |
| Boot drops to emergency mode | All declared subvolumes exist |
| Secrets fail to decrypt | `~/.ssh/id_ed25519` was restored correctly |
