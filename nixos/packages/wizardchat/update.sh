#!/usr/bin/env nix-shell
#!nix-shell --pure -i bash -p bash cacert curl jq nix
# shellcheck shell=bash

set -euo pipefail

project_id=88253244
package_name=wizardchat-desktop
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
package_file="${script_dir}/package.nix"
curl_args=(--fail --location --silent --show-error)

latest="$(
  curl "${curl_args[@]}" \
    "https://gitlab.com/api/v4/projects/${project_id}/packages/generic/${package_name}/stable/latest.json"
)"
version="$(jq --exit-status --raw-output '.version | select(type == "string")' <<<"$latest")"
tag="$(jq --exit-status --raw-output '.tag | select(type == "string")' <<<"$latest")"
tarball_url="$(jq --exit-status --raw-output '.downloads.tarball | select(type == "string")' <<<"$latest")"

if [[ ! "$version" =~ ^[0-9][0-9A-Za-z.+-]*$ ]] || [[ "$tag" != "v${version}" ]]; then
  echo "wizardchat update: unexpected release version '$version' / tag '$tag'" >&2
  exit 1
fi

tarball_name="wizardchat-${version}-linux-x86_64.tar.gz"
expected_url="https://gitlab.com/api/v4/projects/${project_id}/packages/generic/${package_name}/v${version}/${tarball_name}"
if [[ "$tarball_url" != "$expected_url" ]]; then
  echo "wizardchat update: tarball URL changed; expected '$expected_url', got '$tarball_url'" >&2
  exit 1
fi

if [[ "$(grep -Ec '^  version = "[^"]*";$' "$package_file")" -ne 1 ]]; then
  echo "wizardchat update: could not find a unique version line in $package_file" >&2
  exit 1
fi
current_version="$(sed -n -E 's/^  version = "([^"]*)";$/\1/p' "$package_file")"
if [[ "$current_version" == "$version" ]]; then
  echo "wizardchat is already up to date ($version)"
  exit 0
fi

package_id="$(
  curl "${curl_args[@]}" --get \
    "https://gitlab.com/api/v4/projects/${project_id}/packages" \
    --data-urlencode "package_type=generic" \
    --data-urlencode "package_name=${package_name}" \
    --data-urlencode "package_version=${tag}" |
    jq --exit-status --raw-output '.[0].id | select(type == "number")'
)"

hash_hex="$(
  curl "${curl_args[@]}" --get \
    "https://gitlab.com/api/v4/projects/${project_id}/packages/${package_id}/package_files" \
    --data-urlencode "per_page=100" |
    jq --exit-status --raw-output --arg file_name "$tarball_name" \
      '.[] | select(.file_name == $file_name) | .file_sha256 | select(type == "string")'
)"

if [[ ! "$hash_hex" =~ ^[0-9a-f]{64}$ ]]; then
  echo "wizardchat update: invalid sha256 '$hash_hex' for $tarball_name" >&2
  exit 1
fi
hash="$(nix hash convert --hash-algo sha256 --to sri "$hash_hex")"
if [[ ! "$hash" =~ ^sha256-[A-Za-z0-9+/=]+$ ]]; then
  echo "wizardchat update: failed to convert sha256 to SRI" >&2
  exit 1
fi

if [[ "$(grep -Ec '^    hash = "sha256-[A-Za-z0-9+/=]+";$' "$package_file")" -ne 1 ]]; then
  echo "wizardchat update: could not find a unique source hash line in $package_file" >&2
  exit 1
fi

tmp="$(mktemp --tmpdir wizardchat-package.XXXXXX)"
trap 'rm -f "$tmp"' EXIT
sed -E \
  -e "s|^(  version = )\"[^\"]*\";$|\1\"${version}\";|" \
  -e "s|^(    hash = )\"[^\"]*\";$|\1\"${hash}\";|" \
  "$package_file" > "$tmp"
grep -qx "  version = \"${version}\";" "$tmp"
grep -qx "    hash = \"${hash}\";" "$tmp"
chmod --reference="$package_file" "$tmp"
mv "$tmp" "$package_file"
trap - EXIT

echo "wizardchat: ${current_version} -> ${version}"
