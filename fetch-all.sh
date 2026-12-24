#!/usr/bin/env bash
# fetch-all.sh - download the pinned source tarballs of the air-gapped
# OpenShift pipeline without Git.
#
# GitHub's "Download ZIP" for the umbrella repo leaves the submodules empty,
# so this script fetches each component directly from its pinned ref.
# Needs only bash, curl, and tar. Downloads only from https://github.com/ReapeRMF/.
set -euo pipefail

readonly BASE_URL="https://github.com/ReapeRMF"

# Components in pipeline order. Each ref matches the submodule pin recorded
# in this repository (see "git submodule status").
readonly COMPONENTS=(
  btb-public
  ocp-airgap
  ocp-metal-ui
  ocp-bastion-bootc
  ocp-virtual-metal-lab
)

component_ref() {
  case "$1" in
    btb-public)            printf '%s\n' '601833739e9996381c304a307c18839db4aeaaf9' ;;
    ocp-airgap)            printf '%s\n' '242ca93210362bc10c4858be98549be1b2b0c22d' ;;
    ocp-metal-ui)          printf '%s\n' 'aa79617caca00a455d6645e4ebf182c3f33fe253' ;;
    ocp-bastion-bootc)     printf '%s\n' 'e9e409ff03481af3fe0a859f7794f2a8b8aa1ff3' ;;
    ocp-virtual-metal-lab) printf '%s\n' '0e65900590a99d6cb7de5876ff0b0096d7ac51bb' ;;
    *) return 1 ;;
  esac
}

is_known_component() {
  local c
  for c in "${COMPONENTS[@]}"; do
    [[ "$c" == "$1" ]] && return 0
  done
  return 1
}

usage() {
  cat <<'EOF'
Usage: ./fetch-all.sh [options] [component ...]

Download and extract the pinned source tarballs of the air-gapped OpenShift
pipeline. Use this when you do not have Git (GitHub's "Download ZIP" leaves
the submodules of this repo empty).

Components (default: all five, in this order):
  btb-public            Kickstart bastion / USB drive builder
  ocp-airgap            PXE hardware discovery + collector
  ocp-metal-ui          Web UI (:3003) + PostgreSQL
  ocp-bastion-bootc     Image Mode (bootc) bastion prototype
  ocp-virtual-metal-lab KVM/libvirt virtual bare-metal lab

Options:
  --dest <dir>   Directory to put the component folders in (default: .)
  --force        Replace an existing non-empty component folder
  --dry-run      Show what would be downloaded and where; change nothing
  -h, --help     Show this help

Examples:
  ./fetch-all.sh
  ./fetch-all.sh --dry-run
  ./fetch-all.sh ocp-airgap
  ./fetch-all.sh --dest ~/ocp-suite ocp-airgap ocp-metal-ui
  ./fetch-all.sh --force btb-public

Existing non-empty component folders are skipped unless --force is given.
Each download is extracted into a temporary folder first and moved into
place only when it is complete, so a failed download never leaves a
half-extracted folder behind.
EOF
}

die_usage() {
  printf 'fetch-all.sh: %s\n\n' "$1" >&2
  usage >&2
  exit 2
}

die() {
  printf 'fetch-all.sh: %s\n' "$1" >&2
  exit 1
}

dest="."
force=0
dry_run=0
selected=()

while (($# > 0)); do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --dry-run)
      dry_run=1
      shift
      ;;
    --force)
      force=1
      shift
      ;;
    --dest)
      (($# >= 2)) || die_usage "--dest needs a directory argument"
      [[ -n "$2" ]] || die_usage "--dest needs a non-empty directory argument"
      dest="$2"
      shift 2
      ;;
    --dest=*)
      dest="${1#--dest=}"
      [[ -n "$dest" ]] || die_usage "--dest needs a non-empty directory argument"
      shift
      ;;
    --)
      shift
      while (($# > 0)); do
        is_known_component "$1" || die_usage "unknown component: $1"
        selected+=("$1")
        shift
      done
      ;;
    -*)
      die_usage "unknown option: $1"
      ;;
    *)
      is_known_component "$1" || die_usage "unknown component: $1"
      selected+=("$1")
      shift
      ;;
  esac
done

if ((${#selected[@]} == 0)); then
  selected=("${COMPONENTS[@]}")
fi

# Drop duplicates, keeping the first occurrence and the given order.
wanted=()
for name in "${selected[@]}"; do
  dup=0
  for seen in ${wanted[@]+"${wanted[@]}"}; do
    [[ "$seen" == "$name" ]] && dup=1
  done
  ((dup)) || wanted+=("$name")
done

dir_nonempty() {
  (
    shopt -s nullglob dotglob
    entries=("$1"/*)
    ((${#entries[@]} > 0))
  )
}

# Classify an existing target: fetch, skip, replace, symlink, or notdir.
plan_target() {
  local target="$1"
  if [[ -L "$target" ]]; then
    printf '%s\n' 'symlink'
  elif [[ -e "$target" && ! -d "$target" ]]; then
    printf '%s\n' 'notdir'
  elif [[ -d "$target" ]] && dir_nonempty "$target"; then
    if ((force)); then printf '%s\n' 'replace'; else printf '%s\n' 'skip'; fi
  else
    printf '%s\n' 'fetch'
  fi
}

if ((dry_run)); then
  printf 'Dry run: nothing will be downloaded or changed.\n'
  printf 'Destination: %s\n' "$dest"
  for name in "${wanted[@]}"; do
    ref="$(component_ref "$name")"
    url="${BASE_URL}/${name}/archive/${ref}.tar.gz"
    target="${dest%/}/${name}"
    action="$(plan_target "$target")"
    case "$action" in
      skip)    printf 'SKIP    %s -> %s (exists and is not empty; use --force)\n' "$name" "$target" ;;
      replace) printf 'REPLACE %s\n  %s -> %s\n' "$name" "$url" "$target" ;;
      symlink) printf 'ERROR   %s: %s is a symlink; refusing\n' "$name" "$target" ;;
      notdir)  printf 'ERROR   %s: %s exists and is not a directory\n' "$name" "$target" ;;
      *)       printf 'FETCH   %s\n  %s -> %s\n' "$name" "$url" "$target" ;;
    esac
  done
  exit 0
fi

for tool in curl tar mktemp; do
  command -v "$tool" >/dev/null 2>&1 || die "required tool not found: $tool"
done

if [[ -e "$dest" && ! -d "$dest" ]]; then
  die "--dest $dest exists and is not a directory"
fi
mkdir -p -- "$dest" || die "cannot create --dest $dest"

workdir=""
cleanup() {
  if [[ -n "$workdir" && -d "$workdir" ]]; then
    rm -rf -- "$workdir"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

fetched=0
skipped=0

for name in "${wanted[@]}"; do
  ref="$(component_ref "$name")"
  url="${BASE_URL}/${name}/archive/${ref}.tar.gz"
  target="${dest%/}/${name}"

  case "$url" in
    "${BASE_URL}/"*) ;;
    *) die "refusing unexpected download URL: $url" ;;
  esac

  action="$(plan_target "$target")"
  case "$action" in
    skip)
      printf 'Skipping %s: %s already exists and is not empty (use --force to replace it).\n' "$name" "$target"
      skipped=$((skipped + 1))
      continue
      ;;
    symlink)
      die "$target is a symlink; refusing to write through it"
      ;;
    notdir)
      die "$target exists and is not a directory"
      ;;
  esac

  if [[ -z "$workdir" ]]; then
    workdir="$(mktemp -d -- "${dest%/}/.fetch-all.XXXXXX")" || die "cannot create a temporary folder in $dest"
  fi

  archive="${workdir}/${name}.tar.gz"
  stage="${workdir}/${name}.extract"
  mkdir -p -- "$stage"

  printf 'Fetching %s (%s)...\n' "$name" "$ref"
  curl -fsSL --proto '=https' --proto-redir '=https' --retry 2 -o "$archive" -- "$url" \
    || die "download failed: $url"

  tar -xzf "$archive" -C "$stage" --strip-components=1 \
    || die "could not extract $archive"

  # Move any existing target aside first, so a failed move can be undone.
  backup=""
  if [[ -e "$target" ]]; then
    backup="${workdir}/${name}.old"
    mv -- "$target" "$backup" || die "cannot move existing $target aside"
  fi
  if ! mv -- "$stage" "$target"; then
    if [[ -n "$backup" ]]; then
      mv -- "$backup" "$target" || true
    fi
    die "cannot move extracted $name into $target"
  fi
  if [[ -n "$backup" ]]; then
    rm -rf -- "$backup"
  fi

  printf 'Done: %s -> %s\n' "$name" "$target"
  fetched=$((fetched + 1))
done

printf 'Finished: %d fetched, %d skipped.\n' "$fetched" "$skipped"
