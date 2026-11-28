#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
package_output="${1:-$repo_root/artifacts/packages}"
trusted_temp_root="${RUNNER_TEMP:-${TMPDIR:-/tmp}}"
work_root="${2:-$trusted_temp_root/asi-backbone-dast-template}"
project_name="AsiBackboneDastTemplate"

trusted_temp_root="$(realpath -m -- "$trusted_temp_root")"
work_root="$(realpath -m -- "$work_root")"
expected_work_root="$trusted_temp_root/asi-backbone-dast-template"
if [ "$work_root" != "$expected_work_root" ]; then
  echo "DAST work root must be the dedicated temporary path $expected_work_root: $work_root" >&2
  exit 1
fi
project_dir="$work_root/$project_name"

if [[ "$package_output" != /* ]]; then
  package_output="$repo_root/$package_output"
fi

if [ ! -d "$package_output" ]; then
  echo "Package output directory was not found: $package_output" >&2
  exit 1
fi

template_package="$(find "$package_output" -maxdepth 1 -name 'AsiBackbone.Templates.*.nupkg' -type f | sort | tail -n 1)"
if [ -z "$template_package" ]; then
  echo "AsiBackbone.Templates package was not found in $package_output." >&2
  exit 1
fi

rm -rf -- "$work_root"
mkdir -p "$work_root/.dotnet-home" "$work_root/.nuget/packages"

cat > "$work_root/NuGet.config" <<NUGETCONFIG
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <packageSources>
    <clear />
    <add key="local-asi-backbone" value="$package_output" />
    <add key="nuget.org" value="https://api.nuget.org/v3/index.json" />
  </packageSources>
  <packageSourceMapping>
    <packageSource key="local-asi-backbone">
      <package pattern="AsiBackbone.*" />
    </packageSource>
    <packageSource key="nuget.org">
      <package pattern="*" />
    </packageSource>
  </packageSourceMapping>
</configuration>
NUGETCONFIG

export DOTNET_CLI_HOME="$work_root/.dotnet-home"
export DOTNET_ADD_GLOBAL_TOOLS_TO_PATH=false
export NUGET_PACKAGES="$work_root/.nuget/packages"

dotnet new install "$template_package"
dotnet new asibackbone-webapi \
  --name "$project_name" \
  --output "$project_dir" \
  --hostStyle plain

project_file="$project_dir/$project_name.csproj"
dotnet restore "$project_file" \
  --locked-mode \
  --configfile "$work_root/NuGet.config"
dotnet build "$project_file" \
  --configuration Release \
  --no-restore

printf '%s\n' "$project_file"
