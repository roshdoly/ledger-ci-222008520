#!/usr/bin/env bash
# generate_ledger.sh - Builds a Markdown Payment Ledger Audit Report
# Usage: ./scripts/generate_ledger.sh [target_dir]   (default: batches)

target_dir="${1:-batches}"
maintainer_id="222008520"
high_value_limit=500

# --- Validate input directory ---
if [[ ! -d "$target_dir" ]]; then
  echo "ERROR: directory '$target_dir' does not exist." >&2
  exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)
shopt -u nullglob

if (( ${#csv_files[@]} == 0 )); then
  echo "ERROR: no .csv files found in '$target_dir'." >&2
  exit 1
fi

# --- Counters ---
total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0
declare -A cat_tx
declare -A cat_approved
declare -A cat_issues

# --- Process every CSV file ---
for (( i = 0; i < ${#csv_files[@]}; i++ )); do
  filepath="${csv_files[$i]}"
  while IFS=, read -r tx_id category status amount; do
    [[ -z "$tx_id" ]] && continue

    (( total_tx++ ))
    cat_tx["$category"]=$(( ${cat_tx["$category"]:-0} + 1 ))
    : "${cat_approved["$category"]:=0}"
    : "${cat_issues["$category"]:=0}"

    if [[ "$status" == "APPROVED" ]]; then
      (( approved_volume += amount ))
      cat_approved["$category"]=$(( ${cat_approved["$category"]} + amount ))
    elif [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
      (( total_issues++ ))
      cat_issues["$category"]=$(( ${cat_issues["$category"]} + 1 ))
    fi

    if (( amount > high_value_limit )); then
      (( high_value_tx++ ))
    fi
  done < "$filepath"
done

# --- Output Markdown report ---
echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: $maintainer_id"
echo "-Total Transactions: $total_tx"
echo "-Approved Volume: \$$approved_volume"
echo "-Flagged or Declined: $total_issues"
echo "-High-Value Transactions (>$high_value_limit): $high_value_tx"
echo ""
echo "## Breakdown by Category"
for category in "${!cat_tx[@]}"; do
  if (( ${cat_issues["$category"]} > 0 )); then
    tag="[REVIEW]"
  else
    tag="[CLEAR]"
  fi
  echo "-$category: ${cat_tx["$category"]} transactions (\$${cat_approved["$category"]} approved, ${cat_issues["$category"]} issues) $tag"
done | sort
CARD_NUMBER=4111-2222-3333-4444
