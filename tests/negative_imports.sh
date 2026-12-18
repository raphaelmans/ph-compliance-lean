#!/usr/bin/env bash
# Run from the repository root after lake build.
set -euo pipefail

repo=$PWD
TMPDIR=$(mktemp -d "$repo/.negative-imports.XXXXXXXX")
trap 'rm -rf "$TMPDIR"' EXIT
base_path=$(lake env printenv LEAN_PATH)
built="$repo/.lake/build/lib/lean"

compile_module() {
  lean -o "$olean/$1.olean" "$1.lean"
}

check_boundary() (
  local name=$1 module=$2 dependency=$3 expected=$4
  local work="$TMPDIR/$name/work" olean="$TMPDIR/$name/olean"
  mkdir -p "$work" "$olean/OracleCli"
  cp -R PhComplianceLean PhPlatformPolicies UseCases OracleCli Main.lean \
    PhComplianceLean.lean PhPlatformPolicies.lean UseCases.lean lean-toolchain "$work/"

  # Lean can resolve an entire namespace from the first matching directory.
  # Give each case private copies of its siblings and any companion artifacts.
  cp -R "$built/PhComplianceLean" "$built/PhPlatformPolicies" "$built/UseCases" "$olean/"
  cp "$built/PhComplianceLean.olean" "$built/PhPlatformPolicies.olean" "$built/UseCases.olean" "$olean/"
  export LEAN_PATH="$olean:$base_path"
  cd "$work"

  # Run the real source-tree walk and resolved-edge check before injecting a fault.
  local checker=OracleCli/Architecture
  if [[ $name == standalone ]]; then checker=PhComplianceLean/Architecture; fi
  compile_module "$checker"
  local file=${module//.//}
  if [[ $name == employer || $name == sena || $name == nlrc ]]; then
    { printf 'import %s\n' "$dependency"; cat "$file.lean"; } > modified.lean
    mv modified.lean "$file.lean"
    compile_module "$file"
  else
    printf 'import %s\n' "$dependency" > "$file.lean"
    compile_module "$file"
    local root=${module%%.*}
    if [[ $name == standalone ]]; then root=$checker; fi
    { printf 'import %s\n' "$module"; cat "$root.lean"; } > modified.lean
    mv modified.lean "$root.lean"
    if [[ $root != "$checker" ]]; then compile_module "$root"; fi
  fi

  if compile_module "$checker" > firewall.log 2>&1; then
    printf 'FAIL %s: forbidden import compiled\n' "$name" >&2
    exit 1
  fi
  if ! grep -Fq -- "$expected" firewall.log; then
    printf 'FAIL %s: expected %s\n' "$name" "$expected" >&2
    cat firewall.log >&2
    exit 1
  fi
  printf 'PASS %s: %s\n' "$name" "$expected"
)

check_boundary statutory PhComplianceLean.Modules.BadProbe PhPlatformPolicies.ProviderPolicies \
  'Forbidden dependency: PhComplianceLean.Modules.BadProbe imports PhPlatformPolicies.ProviderPolicies'
check_boundary policy PhPlatformPolicies.BadProbe PhComplianceLean.Model \
  'Forbidden dependency: PhPlatformPolicies.BadProbe imports PhComplianceLean.Model'
check_boundary employer PhComplianceLean.Modules.StartupEmployerTriggers PhComplianceLean.Model \
  'Forbidden employer dependency: PhComplianceLean.Model'
check_boundary standalone PhComplianceLean.Modules.BadProbe PhPlatformPolicies.ProviderPolicies \
  'Forbidden provider dependency: PhComplianceLean.Modules.BadProbe imports PhPlatformPolicies.ProviderPolicies'
check_boundary sena PhComplianceLean.Modules.SenaConciliation PhComplianceLean.Model \
  'Forbidden sena dependency: PhComplianceLean.Model'
check_boundary kernel_usecase PhComplianceLean.Modules.BadProbe UseCases.Contract \
  'Forbidden dependency: PhComplianceLean.Modules.BadProbe imports UseCases.Contract'
check_boundary usecase_policy UseCases.BadProbe PhPlatformPolicies.ProviderPolicies \
  'Forbidden use-case dependency: UseCases.BadProbe imports PhPlatformPolicies.ProviderPolicies'
check_boundary nlrc PhComplianceLean.Modules.NlrcComplaintCatalog PhComplianceLean.Model \
  'Forbidden nlrc dependency: PhComplianceLean.Model'
